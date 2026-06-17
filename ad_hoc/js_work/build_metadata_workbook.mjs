import fs from "node:fs/promises";
import { SpreadsheetFile, Workbook } from "@oai/artifact-tool";

const metadataDir = "../../data/metadata";
const outputPath = `${metadataDir}/metadata_review.xlsx`;

const sheets = [
  {
    name: "README",
    rows: [
      ["CodeZero Metadata Review"],
      [""],
      ["Purpose", "Human-readable workbook for browsing metadata about the raw datasets."],
      ["Source", "Generated from CSV files in data/metadata/."],
      ["Note", "CSV files remain the canonical machine-readable metadata. This workbook is for review."],
      [""],
      ["Tab", "Description"],
      ["Source manifest", "Active raw files, raw directories, files discovered inside active directories, and stored/excluded files."],
      ["Data inventory", "Loaded datasets with rows and columns."],
      ["Variable dictionary", "Column names, R classes, missingness, and distinct value counts."],
      ["Row grain", "Row counts and unique key counts used to understand dataset grain."],
      ["Key categories", "Observed values for important categorical columns."]
    ]
  },
  { name: "Source manifest", csv: "source_file_manifest.csv" },
  { name: "Data inventory", csv: "data_inventory.csv" },
  { name: "Variable dictionary", csv: "variable_dictionary.csv" },
  { name: "Row grain", csv: "row_grain_dictionary.csv" },
  { name: "Key categories", csv: "key_category_values.csv" }
];

function parseCsv(text) {
  const rows = [];
  let row = [];
  let cell = "";
  let inQuotes = false;

  for (let i = 0; i < text.length; i++) {
    const ch = text[i];
    const next = text[i + 1];
    if (ch === '"' && inQuotes && next === '"') {
      cell += '"';
      i++;
    } else if (ch === '"') {
      inQuotes = !inQuotes;
    } else if (ch === "," && !inQuotes) {
      row.push(cell);
      cell = "";
    } else if ((ch === "\n" || ch === "\r") && !inQuotes) {
      if (ch === "\r" && next === "\n") i++;
      row.push(cell);
      if (row.some((v) => v !== "")) rows.push(row);
      row = [];
      cell = "";
    } else {
      cell += ch;
    }
  }

  if (cell || row.length) {
    row.push(cell);
    rows.push(row);
  }

  return rows.map((r) => r.map((v) => {
    if (/^-?\d+(\.\d+)?$/.test(v)) return Number(v);
    if (v === "TRUE") return true;
    if (v === "FALSE") return false;
    return v;
  }));
}

function columnName(index) {
  let name = "";
  let n = index + 1;
  while (n > 0) {
    const rem = (n - 1) % 26;
    name = String.fromCharCode(65 + rem) + name;
    n = Math.floor((n - 1) / 26);
  }
  return name;
}

function writeRows(sheet, rows) {
  const rowCount = rows.length;
  const colCount = Math.max(...rows.map((r) => r.length));
  const range = sheet.getRange(`A1:${columnName(colCount - 1)}${rowCount}`);
  range.values = rows.map((r) => [...r, ...Array(colCount - r.length).fill(null)]);
  return { rowCount, colCount };
}

function formatSheet(sheet, rowCount, colCount, isReadme = false) {
  sheet.showGridLines = false;
  const used = sheet.getRange(`A1:${columnName(colCount - 1)}${rowCount}`);
  used.format.wrapText = true;

  if (isReadme) {
    sheet.getRange("A1:B1").merge();
    sheet.getRange("A1").format.font.bold = true;
    sheet.getRange("A1").format.font.size = 16;
    sheet.getRange("A7:B7").format.font.bold = true;
    sheet.getRange("A7:B7").format.fill.color = "#DDEBE7";
    sheet.getRange("A:B").format.columnWidthPx = 280;
    return;
  }

  const header = sheet.getRange(`A1:${columnName(colCount - 1)}1`);
  header.format.font.bold = true;
  header.format.fill.color = "#DDEBE7";
  header.format.wrapText = true;
  sheet.freezePanes.freezeRows(1);

  for (let col = 0; col < colCount; col++) {
    const width = col === 0 ? 180 : col === 1 ? 300 : 160;
    sheet.getRange(`${columnName(col)}:${columnName(col)}`).format.columnWidthPx = width;
  }
}

const workbook = Workbook.create();

for (const spec of sheets) {
  const sheet = workbook.worksheets.add(spec.name);
  const rows = spec.rows ?? parseCsv(await fs.readFile(`${metadataDir}/${spec.csv}`, "utf8"));
  const { rowCount, colCount } = writeRows(sheet, rows);
  formatSheet(sheet, rowCount, colCount, spec.name === "README");
}

const errors = await workbook.inspect({
  kind: "match",
  searchTerm: "#REF!|#DIV/0!|#VALUE!|#NAME\\?|#N/A",
  options: { useRegex: true, maxResults: 100 },
  summary: "formula error scan"
});
console.log(errors.ndjson);

await workbook.render({ sheetName: "README", range: "A1:B12", scale: 1 });
const output = await SpreadsheetFile.exportXlsx(workbook);
await output.save(outputPath);
console.log(`Saved ${outputPath}`);
