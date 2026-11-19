import { spawnSync } from "node:child_process";
import { mkdir, writeFile } from "node:fs/promises";
import path from "node:path";
import { fileURLToPath } from "node:url";

const here = path.dirname(fileURLToPath(import.meta.url));
const worker = path.resolve(here, "..");
const sourceAsOf = "2024-05-31";
const sourceUrl = "https://www.bai.gov.ph/media/mdqg4wkj/bai-darfo-registered-veterinary-facilities-as-of-may-31-2024.pdf";

// Transcribed from the Bureau of Animal Industry's May 31, 2024 registry.
// Addresses are kept verbatim; no coordinates or current operating status are inferred.
const facilities = [
  ["VET-S-0049", "VET - S - 0049", "ASSISI VETERINARY CLINIC", "100 General Castañeda, Barangay Poblacion IV-B, Imus, Cavite", "Renewal", "2022-12-02", "2025-12-02", "IV-A"],
  ["VET-H-0497", "VET - H - 0497", "CONSULT-A-VET IMUS VETERINARY CLINIC", "Barangay Malagasang II-A, Imus City, Cavite", "New", "2024-03-22", "2025-03-22", "IV-A"],
  ["VET-NS-0322", "VET - NS - 0322", "CAREPOINT ANIMAL CLINIC", "321-E Monzon Commercial, Santero Subdivision, Habay 1, 1st Cavite Industrial Estate, Cavite", "New", "2023-08-04", "2024-08-04", "IV-A"],
  ["VCH-0477", "VCH - 0477", "CRITTERS AGRIVET & PETCARE CLINIC", "Barangay Salawag, Dasmariñas, Cavite", "Renewal", "2022-10-11", "2025-10-11", "IV-A"],
  ["VET-NS-0439", "VET - NS - 0439", "MAGO PETCARE ANIMAL CLINIC AND VETERINARY SUPPLIES", "Block 38 Lot IE Classic Miles Subdivision, Barangay Salawag, Dasmariñas, Cavite", "New", "2023-12-22", "2024-12-22", "IV-A"],
  ["VET-S-0231", "VET - S - 0231", "PAWSSENTIALS PET CLINIC", "Unit E RBT Building, Tirona Highway, Mabolo 1, Bacoor City, Cavite", "New", "2023-06-06", "2024-06-06", "IV-A"],
  ["VET-NS-0274", "VET - NS - 0274", "PAWSSENTIALS PET CLINIC", "51 D5J’s Building, Don P. Campos Avenue, Zone 2, Dasmariñas City, Cavite", "New", "2023-07-04", "2024-07-04", "IV-A"],
  ["VCH-0705", "VCH - 0705", "P-BEE SNOOPY AND BUDDY VETERINARY CLINIC", "Barangay San Vicente II, Silang, Cavite", "Renewal", "2023-11-13", "2026-11-13", "IV-A"],
  ["VET-S-0409", "VET - S - 0409", "PETSTREET VETERINARY CLINIC", "9011 LB Epza Diversion Road, Magdalo, Barangay Potol, Kawit, Cavite", "New", "2023-11-20", "2024-11-20", "IV-A"],
  ["VET-S-0285", "VET - S - 0285", "VET CORNER VETERINARY CLINIC", "50 Niog 2 Niog Street, Bacoor, Cavite", "New", "2023-07-06", "2024-07-06", "IV-A"],
  ["VET-S-0442", "VET - S - 0442", "VET DISTRICT ANIMAL MEDICAL CENTER INC.", "Unit C Baby Boss Building, Governor’s Drive, Sitio Tinungan, Barangay Manggahan, General Trias, Cavite", "New", "2023-12-22", "2024-12-22", "IV-A"],
  ["VET-S-0526", "VET - S - 0526", "BLESSED GERWEL ANIMAL CLINIC", "Barangay San Francisco, General Trias City, Cavite", "New", "2024-05-14", "2025-05-14", "IV-A"],
  ["VET-S-0527", "VET - S - 0527", "ROME BEATI ANIMAL CLINIC", "Barangay Manggahan, General Trias City, Cavite", "New", "2024-05-14", "2025-05-14", "IV-A"],
  ["VET-S-0484", "VET - S - 0484", "THE ARK ANIMAL HEALTH", "Barangay Mabuhay, Carmona, Cavite", "New", "2024-02-29", "2025-02-28", "IV-A"],
];

function sql(value) {
  return `'${String(value).replaceAll("'", "''")}'`;
}

const values = facilities.map((record) =>
  `(${record.map(sql).join(",")},${sql(sourceAsOf)},${sql(sourceUrl)})`,
);
const statement = `INSERT INTO bai_vet_registry (registry_id,registration_no,facility_name,address,registration_type,registered_on,valid_until,region,source_as_of,source_url) VALUES\n${values.join(",\n")}\nON CONFLICT(registry_id) DO UPDATE SET registration_no=excluded.registration_no,facility_name=excluded.facility_name,address=excluded.address,registration_type=excluded.registration_type,registered_on=excluded.registered_on,valid_until=excluded.valid_until,region=excluded.region,source_as_of=excluded.source_as_of,source_url=excluded.source_url;\n`;
const tempDir = path.join(worker, ".wrangler", "tmp");
await mkdir(tempDir, { recursive: true });
const sqlPath = path.join(tempDir, "bai-vet-registry.sql");
await writeFile(sqlPath, statement, "utf8");

for (const args of [
  ["wrangler", "d1", "migrations", "apply", "daily-tail-profiles", "--remote"],
  ["wrangler", "d1", "execute", "daily-tail-profiles", "--remote", "--file", sqlPath],
]) {
  const result = spawnSync("npx", args, {
    cwd: worker,
    stdio: "inherit",
    shell: process.platform === "win32",
  });
  if (result.status !== 0) process.exit(result.status ?? 1);
}
console.log(`Saved ${facilities.length} BAI registry entries (source snapshot: May 31, 2024).`);
