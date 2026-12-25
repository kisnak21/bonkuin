import { createRequire } from 'node:module';
import { mkdir, readFile, readdir, writeFile } from 'node:fs/promises';
import { dirname, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

// Reuse Sharp already installed with the backend's Next.js dependencies.
const root = fileURLToPath(new URL('../', import.meta.url));
const require = createRequire(resolve(root, 'backend/package.json'));
const sharp = require('sharp');
const branding = resolve(root, 'mobile/assets/branding');
const mark = await readFile(resolve(branding, 'bonkuin-mark.svg'), 'utf8');
const glyph = mark.match(/<svg\b[^>]*>([\s\S]*)<\/svg>/)?.[1];
if (!glyph) throw new Error('The canonical Bonkuin SVG mark is missing.');
const background = '#38BDF8';
const iconSvg = (scale) => `<svg xmlns="http://www.w3.org/2000/svg" width="1024" height="1024" viewBox="0 0 100 100">
<rect width="100" height="100" fill="${background}"/>
<g transform="translate(50 50) scale(${scale}) translate(-50 -50)">${glyph}</g>
</svg>\n`;
const normal = iconSvg(0.86);
const maskable = iconSvg(0.68);
await writeFile(resolve(branding, 'bonkuin-icon.svg'), normal);

async function png(path, pixels, svg = normal) {
  await mkdir(dirname(path), { recursive: true });
  await sharp(Buffer.from(svg)).resize(pixels, pixels).removeAlpha().png().toFile(path);
}

await png(resolve(branding, 'bonkuin-icon-1024.png'), 1024);
const res = resolve(root, 'mobile/android/app/src/main/res');
for (const [density, pixels] of Object.entries({ mdpi: 48, hdpi: 72, xhdpi: 96, xxhdpi: 144, xxxhdpi: 192 })) {
  await png(resolve(res, `mipmap-${density}/ic_launcher.png`), pixels);
}

const sourcePaths = [...glyph.matchAll(/<path\b([^>]*)\/>/g)].map(([, attributes]) => {
  const attrs = Object.fromEntries([...attributes.matchAll(/([\w-]+)="([^"]*)"/g)].map(([, key, value]) => [key, value]));
  if (!attrs.d) throw new Error('A source path has no geometry.');
  return `    <path android:pathData="${attrs.d}" android:fillColor="${attrs.fill === 'none' ? '#00000000' : attrs.fill}"` +
    ` android:strokeColor="${attrs.stroke}" android:strokeWidth="${attrs['stroke-width']}"` +
    ` android:strokeLineCap="${attrs['stroke-linecap'] ?? 'butt'}" android:strokeLineJoin="${attrs['stroke-linejoin'] ?? 'miter'}"/>`;
});
if (sourcePaths.length !== 3) throw new Error('Unexpected Bonkuin mark geometry.');
const vector = (content) => `<?xml version="1.0" encoding="utf-8"?>
<vector xmlns:android="http://schemas.android.com/apk/res/android" android:width="108dp" android:height="108dp" android:viewportWidth="100" android:viewportHeight="100">
  <group android:scaleX="0.54" android:scaleY="0.54" android:pivotX="50" android:pivotY="50">
${content}
  </group>
</vector>\n`;
const receipt = glyph.match(/id="receipt"\s+d="([^"]+)"/)?.[1];
if (!receipt) throw new Error('The receipt silhouette is missing.');
const monochrome = vector(`    <path android:fillColor="#000000" android:fillType="evenOdd" android:pathData="${receipt} M34 32 H66 V40 H34 Z M34 50 H56 V58 H34 Z"/>`);
await writeFile(resolve(res, 'drawable/ic_launcher_foreground.xml'), vector(sourcePaths.join('\n')));
await writeFile(resolve(res, 'drawable/ic_launcher_monochrome.xml'), monochrome);
await writeFile(resolve(res, 'values/ic_launcher_colors.xml'), `<?xml version="1.0" encoding="utf-8"?>\n<resources><color name="ic_launcher_background">${background}</color></resources>\n`);
for (const version of [26, 33]) {
  const dir = resolve(res, `mipmap-anydpi-v${version}`);
  await mkdir(dir, { recursive: true });
  await writeFile(resolve(dir, 'ic_launcher.xml'), `<?xml version="1.0" encoding="utf-8"?>
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
  <background android:drawable="@color/ic_launcher_background"/>
  <foreground android:drawable="@drawable/ic_launcher_foreground"/>
${version >= 33 ? '  <monochrome android:drawable="@drawable/ic_launcher_monochrome"/>\n' : ''}</adaptive-icon>\n`);
}

const ios = resolve(root, 'mobile/ios/Runner/Assets.xcassets/AppIcon.appiconset');
const iosIcons = (await readdir(ios)).filter(name => /^Icon-App-.*\.png$/.test(name));
for (const name of iosIcons) {
  const match = name.match(/^Icon-App-([\d.]+)x[\d.]+@(\d)x\.png$/);
  if (!match) throw new Error(`Unexpected iOS icon filename: ${name}`);
  await png(resolve(ios, name), Math.round(Number(match[1]) * Number(match[2])));
}
for (const size of [192, 512]) {
  await png(resolve(root, `mobile/web/icons/Icon-${size}.png`), size);
  await png(resolve(root, `mobile/web/icons/Icon-maskable-${size}.png`), size, maskable);
}
await png(resolve(root, 'mobile/web/favicon.png'), 32);
console.log(`Generated Bonkuin icons: Android legacy/adaptive/themed, ${iosIcons.length} iOS sizes, web and canonical 1024px artwork.`);
