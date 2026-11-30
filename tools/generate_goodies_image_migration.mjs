import { readFile, writeFile } from 'node:fs/promises';
import { dirname, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const root = resolve(dirname(fileURLToPath(import.meta.url)), '..');
const mappings = [
  ['p1', 'orijen.png'],
  ['p2', 'eukanuba.png'],
  ['p3', 'pedigree.png'],
  ['p4', 'iams_chicken.png'],
  ['p5', 'iams_turkey.png'],
  ['p6', 'taste_of_the_wild.jpg'],
  ['p7', 'kit_cat.jpg'],
  ['p8', 'doggo_anti_parasitic_pet_shampoo.jpg'],
  ['p9', 'brit_animals_complete_rabbit_junior_food.jpg'],
  ['p10', 'mixed_harvest.jpg'],
  ['p11', 'spike.jpg'],
  ['p12', 'purple_pet_crate.jpg'],
  ['p13', 'slow_feeder.jpg'],
  ['p14', 'Orijen_Dog_DryFood_Original.webp'],
  ['p15', 'charm_chicken.webp'],
  ['p16', 'brit_care_puppy_milk.webp'],
];

const mimeFor = (filename) => {
  const ext = filename.split('.').at(-1).toLowerCase();
  return ({ png: 'image/png', jpg: 'image/jpeg', jpeg: 'image/jpeg', webp: 'image/webp' })[ext];
};

const sql = [
  `-- Product photo bytes are stored in D1 so the catalog no longer depends on bundled-only images.`,
  `CREATE TABLE IF NOT EXISTS goodies_product_images (`,
  `  product_id TEXT NOT NULL REFERENCES goodies_products(product_id) ON DELETE CASCADE,`,
  `  image_index INTEGER NOT NULL CHECK (image_index BETWEEN 0 AND 4),`,
  `  mime_type TEXT NOT NULL CHECK (mime_type IN ('image/jpeg', 'image/png', 'image/webp', 'image/gif')),`,
  `  image_data TEXT NOT NULL,`,
  `  created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,`,
  `  PRIMARY KEY (product_id, image_index)`,
  `);`,
  `CREATE INDEX IF NOT EXISTS goodies_product_images_product_idx ON goodies_product_images(product_id, image_index);`,
];

for (const [productId, filename] of mappings) {
  const path = resolve(root, 'assets', 'images', 'pet_shop', filename);
  const bytes = await readFile(path);
  if (bytes.byteLength > 200 * 1024) {
    throw new Error(`${filename} exceeds the 200 KB product photo limit.`);
  }
  const base64 = bytes.toString('base64');
  sql.push(
    `INSERT INTO goodies_product_images (product_id, image_index, mime_type, image_data) VALUES ('${productId}', 0, '${mimeFor(filename)}', '') ON CONFLICT(product_id, image_index) DO NOTHING;`,
  );
  // D1 caps individual SQL statements at 100 KB. Append base64 in smaller
  // chunks so every migration statement remains well under that ceiling.
  for (let offset = 0; offset < base64.length; offset += 60000) {
    const chunk = base64.slice(offset, offset + 60000);
    sql.push(
      `UPDATE goodies_product_images SET image_data = image_data || '${chunk}' WHERE product_id = '${productId}' AND image_index = 0;`,
    );
  }
}

const output = resolve(root, 'cloudflare', 'worker', 'migrations', '0017_goodies_product_images.sql');
await writeFile(output, `${sql.join('\n')}\n`, 'utf8');
console.log(`Generated ${mappings.length} photo rows (${sql.join('\n').length} SQL characters, max statement ${Math.max(...sql.map((statement) => Buffer.byteLength(statement)))} bytes).`);
