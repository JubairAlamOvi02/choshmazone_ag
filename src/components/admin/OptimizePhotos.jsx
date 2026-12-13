import React, { useState } from 'react';
import { supabase } from '../../lib/supabaseClient';
import { compressImage } from '../../lib/imageCompressor';
import { cacheManager } from '../../lib/cache';
import { settingsParams } from '../../lib/api/settings';
import { Sparkles, RefreshCw, CheckCircle2, AlertCircle } from 'lucide-react';

// One-time tool: shrinks old, oversized photos (big JPG/PNG uploaded before
// automatic compression existed) and points products and site settings
// (banners, category photos, showcase sections) at the small copies. Runs in the admin's browser: no paid image service.
// Old files are NOT deleted, so nothing is lost if something goes wrong.

const BUCKET = 'products';
const PUBLIC_PREFIX = `${import.meta.env.VITE_SUPABASE_URL}/storage/v1/object/public/${BUCKET}/`;
const MAX_BYTES = 100 * 1024;
const URL_RE = /https?:\/\/[^"'\s\\)]+?\.(?:jpe?g|png|webp)/gi;

const isOurPhoto = (u) => typeof u === 'string' && u.startsWith(PUBLIC_PREFIX);

const collectUrls = (value, out) => {
    const text = typeof value === 'string' ? value : JSON.stringify(value ?? '');
    for (const m of text.match(URL_RE) || []) {
        if (isOurPhoto(m)) out.add(m);
    }
};

// Replace every old URL with its new one inside any value (string, array, object)
const replaceUrls = (value, map) => {
    if (value == null) return value;
    let text = typeof value === 'string' ? value : JSON.stringify(value);
    let changed = false;
    for (const [oldUrl, newUrl] of map) {
        if (text.includes(oldUrl)) {
            text = text.split(oldUrl).join(newUrl);
            changed = true;
        }
    }
    if (!changed) return value;
    return typeof value === 'string' ? text : JSON.parse(text);
};

// Run tasks with a small number at the same time
const runPool = async (items, limit, worker) => {
    let next = 0;
    const runners = Array.from({ length: Math.min(limit, items.length) }, async () => {
        while (next < items.length) {
            const i = next++;
            await worker(items[i], i);
        }
    });
    await Promise.all(runners);
};

const kb = (b) => `${Math.round(b / 1024)} KB`;
const mb = (b) => `${(b / 1024 / 1024).toFixed(1)} MB`;

const OptimizePhotos = () => {
    const [phase, setPhase] = useState('idle'); // idle | scanning | ready | working | done | error
    const [scan, setScan] = useState(null);
    const [progress, setProgress] = useState({ done: 0, total: 0 });
    const [result, setResult] = useState(null);
    const [message, setMessage] = useState('');

    const loadEverything = async () => {
        // Category and banner photos live in site_settings
        const [prodRes, setRes] = await Promise.all([
            supabase.from('products').select('id, image_url, images, variants'),
            supabase.from('site_settings').select('key, value')
        ]);
        if (prodRes.error) throw prodRes.error;
        if (setRes.error) throw setRes.error;
        return { products: prodRes.data || [], settings: setRes.data || [] };
    };

    const handleScan = async () => {
        setPhase('scanning');
        setMessage('');
        try {
            const data = await loadEverything();
            const urls = new Set();
            data.products.forEach(p => collectUrls([p.image_url, p.images, p.variants], urls));
            data.settings.forEach(s => collectUrls(s.value, urls));

            // Check each photo's size without downloading it fully
            const list = [...urls];
            const big = [];
            let bigBytes = 0;
            await runPool(list, 6, async (url) => {
                try {
                    const res = await fetch(url, { method: 'HEAD', cache: 'no-store' });
                    const size = Number(res.headers.get('content-length') || 0);
                    if (res.ok && size > MAX_BYTES) {
                        big.push({ url, size });
                        bigBytes += size;
                    }
                } catch { /* unreachable photo: skip it */ }
            });
            big.sort((a, b) => b.size - a.size);
            setScan({ totalPhotos: list.length, big, bigBytes });
            setPhase('ready');
        } catch (err) {
            setMessage(err.message || String(err));
            setPhase('error');
        }
    };

    const handleOptimize = async () => {
        if (!scan || scan.big.length === 0) return;
        setPhase('working');
        setMessage('');
        setProgress({ done: 0, total: scan.big.length });

        const map = new Map();
        let before = 0;
        let after = 0;
        let failed = 0;

        try {
            // 1. Shrink and upload small copies (old files stay untouched)
            await runPool(scan.big, 3, async ({ url, size }) => {
                try {
                    const res = await fetch(url, { cache: 'no-store' });
                    if (!res.ok) throw new Error(`download ${res.status}`);
                    const blob = await res.blob();
                    const name = decodeURIComponent(url.split('/').pop() || 'photo.jpg');
                    const file = new File([blob], name, { type: blob.type || 'image/jpeg' });
                    const small = await compressImage(file, { maxWidth: 1200, maxHeight: 1200, maxSizeBytes: MAX_BYTES });

                    // Only replace when it really got smaller
                    if (!small || small === file || small.size >= size * 0.9) return;

                    const rand = Math.random().toString(36).substring(2, 8);
                    const base = name.replace(/\.[^.]+$/, '').replace(/[^a-zA-Z0-9_-]/g, '_').slice(0, 60);
                    const path = `optimized/${Date.now()}-${rand}-${base}.webp`;
                    const { error } = await supabase.storage.from(BUCKET).upload(path, small, {
                        contentType: 'image/webp',
                        cacheControl: '31536000, public',
                        upsert: false
                    });
                    if (error) throw error;
                    const { data: { publicUrl } } = supabase.storage.from(BUCKET).getPublicUrl(path);
                    map.set(url, publicUrl);
                    before += size;
                    after += small.size;
                } catch (err) {
                    failed++;
                    console.warn('[OptimizePhotos] Skipped', url, err);
                } finally {
                    setProgress(p => ({ ...p, done: p.done + 1 }));
                }
            });

            // 2. Point everything at the small copies (fresh read, so nothing edited meanwhile is lost)
            let updatedProducts = 0;
            let updatedSettings = 0;
            if (map.size > 0) {
                const data = await loadEverything();

                for (const p of data.products) {
                    const next = {
                        image_url: replaceUrls(p.image_url, map),
                        images: replaceUrls(p.images, map),
                        variants: replaceUrls(p.variants, map)
                    };
                    if (JSON.stringify(next) === JSON.stringify({ image_url: p.image_url, images: p.images, variants: p.variants })) continue;
                    const { error } = await supabase.from('products').update(next).eq('id', p.id);
                    if (error) throw error;
                    updatedProducts++;
                }

                for (const s of data.settings) {
                    const next = replaceUrls(s.value, map);
                    if (next === s.value) continue;
                    const { error } = await supabase.from('site_settings').update({ value: next }).eq('key', s.key);
                    if (error) throw error;
                    updatedSettings++;
                }

                cacheManager.invalidatePattern('products_');
                await settingsParams.fetchAll(true).catch(() => {});
            }

            setResult({ optimized: map.size, failed, before, after, updatedProducts, updatedSettings });
            setPhase('done');
        } catch (err) {
            setMessage(err.message || String(err));
            setPhase('error');
        }
    };

    return (
        <div className="bg-white rounded-3xl border border-border/50 p-6 md:p-8 mb-10 shadow-sm">
            <div className="flex flex-col md:flex-row md:items-center justify-between gap-4">
                <div>
                    <h2 className="text-xl font-bold text-text-main font-outfit uppercase tracking-tight flex items-center gap-2">
                        <Sparkles size={20} className="text-secondary" />
                        Optimize old photos
                    </h2>
                    <p className="text-text-muted font-outfit text-sm mt-1">
                        Shrinks old, oversized photos so the website loads faster. Free, runs in this browser. Old files are kept as a backup.
                    </p>
                </div>
                {(phase === 'idle' || phase === 'done' || phase === 'error') && (
                    <button
                        onClick={handleScan}
                        className="flex items-center gap-2 px-6 py-3 rounded-xl bg-primary text-white text-xs font-bold uppercase tracking-widest hover:opacity-90"
                    >
                        <RefreshCw size={14} />
                        Scan photos
                    </button>
                )}
            </div>

            {phase === 'scanning' && (
                <p className="mt-6 text-sm font-outfit text-text-muted">Scanning all photos…</p>
            )}

            {phase === 'ready' && scan && (
                <div className="mt-6 space-y-4 font-outfit">
                    <p className="text-sm">
                        Checked <b>{scan.totalPhotos}</b> photos. <b>{scan.big.length}</b> are larger than 100 KB
                        (together <b>{mb(scan.bigBytes)}</b>).
                    </p>
                    {scan.big.length > 0 ? (
                        <>
                            <ul className="text-xs text-text-muted max-h-40 overflow-auto border border-border/50 rounded-xl p-3">
                                {scan.big.slice(0, 50).map(b => (
                                    <li key={b.url} className="truncate">{kb(b.size)} · {decodeURIComponent(b.url.split('/').pop())}</li>
                                ))}
                                {scan.big.length > 50 && <li>… and {scan.big.length - 50} more</li>}
                            </ul>
                            <button
                                onClick={handleOptimize}
                                className="flex items-center gap-2 px-6 py-3 rounded-xl bg-secondary text-white text-xs font-bold uppercase tracking-widest hover:opacity-90"
                            >
                                <Sparkles size={14} />
                                Optimize {scan.big.length} photos
                            </button>
                            <p className="text-xs text-text-muted">Keep this page open until it finishes.</p>
                        </>
                    ) : (
                        <p className="text-sm text-green-600 flex items-center gap-2"><CheckCircle2 size={16} /> All photos are already small.</p>
                    )}
                </div>
            )}

            {phase === 'working' && (
                <div className="mt-6 font-outfit">
                    <p className="text-sm mb-2">Optimizing… {progress.done} / {progress.total}. Keep this page open.</p>
                    <div className="w-full h-2 bg-gray-100 rounded-full overflow-hidden">
                        <div
                            className="h-full bg-secondary transition-all"
                            style={{ width: `${progress.total ? (progress.done / progress.total) * 100 : 0}%` }}
                        />
                    </div>
                </div>
            )}

            {phase === 'done' && result && (
                <div className="mt-6 text-sm font-outfit space-y-1">
                    <p className="text-green-600 font-bold flex items-center gap-2"><CheckCircle2 size={16} /> Done</p>
                    <p>Optimized <b>{result.optimized}</b> photos: {mb(result.before)} → <b>{mb(result.after)}</b>.</p>
                    <p>Updated {result.updatedProducts} products and {result.updatedSettings} site settings (banners, categories, sections).</p>
                    {result.failed > 0 && <p className="text-amber-600">{result.failed} photos were skipped (could not be read). They still work as before.</p>}
                </div>
            )}

            {phase === 'error' && (
                <p className="mt-6 text-sm text-red-600 font-outfit flex items-center gap-2">
                    <AlertCircle size={16} /> Something went wrong: {message}
                </p>
            )}
        </div>
    );
};

export default OptimizePhotos;
