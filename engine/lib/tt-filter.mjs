// SPDX-License-Identifier: AGPL-3.0-only
import fsp from 'node:fs/promises';
import path from 'node:path';

const SKIPPED_SEGMENTS = new Set(['.git', 'node_modules']);
const SELF_DIRS = ['extensions/third-party/stsync', 'default-user/extensions/stsync'];
const EXTENSION_ROOTS = {
    'extensions.third_party': ['extensions/third-party', 'public/scripts/extensions/third-party'],
    'extensions.local': ['default-user/extensions', 'data/default-user/extensions'],
};
const PLAN_MANIFEST = { '/v2/sync/push-plan': 'source_manifest', '/v2/sync/pull-plan': 'target_manifest' };

export const planManifestKey = (pathname) => PLAN_MANIFEST[pathname] ?? null;

export function isTtExcluded(p) {
    if (SELF_DIRS.some((d) => p === d || p.startsWith(`${d}/`))) return true;
    return p.split('/').some((s) => SKIPPED_SEGMENTS.has(s));
}

const ttsyncIgnores = (name) => name === '.staging' || name.startsWith('.tmp-') || name.endsWith('.ttsync.tmp');

export async function cloudExcludedEntries(root, datasetIds) {
    const out = [];
    const walk = async (wire, local, excluded) => {
        let items;
        try {
            items = await fsp.readdir(local, { withFileTypes: true });
        } catch {
            return;
        }
        for (const item of items) {
            if (item.isSymbolicLink() || ttsyncIgnores(item.name)) continue;
            const p = `${wire}/${item.name}`;
            const full = path.join(local, item.name);
            const inside = excluded || isTtExcluded(p);
            if (item.isDirectory()) {
                await walk(p, full, inside);
            } else if (item.isFile() && inside) {
                const st = await fsp.stat(full, { bigint: true }).catch(() => null);
                if (st) out.push({ path: p, size_bytes: Number(st.size), modified_ms: Number(st.mtimeNs / 1000000n) });
            }
        }
    };
    for (const id of new Set(datasetIds)) {
        const roots = EXTENSION_ROOTS[id];
        if (roots) await walk(roots[0], path.join(root, ...roots[1].split('/')), false);
    }
    return out;
}

export async function rewritePlanRequest(request, key, root) {
    const manifest = request?.[key];
    if (!manifest || !Array.isArray(manifest.entries)) return { request, dropped: 0, mirrored: 0 };
    const ids = Array.isArray(request.selection?.dataset_ids) ? request.selection.dataset_ids.map(String) : [];
    const kept = manifest.entries.filter((e) => !isTtExcluded(String(e?.path ?? '')));
    const mirrored = await cloudExcludedEntries(root, ids);
    return {
        request: { ...request, [key]: { ...manifest, entries: [...kept, ...mirrored] } },
        dropped: manifest.entries.length - kept.length,
        mirrored: mirrored.length,
    };
}
