import fs from "node:fs/promises";
import { SpreadsheetFile, Workbook } from "@oai/artifact-tool";

const outDir = "../../outputs/08_exploratory_analysis/initial_exploration";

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
    return v;
  }));
}

async function readCsv(name) {
  return parseCsv(await fs.readFile(`${outDir}/${name}`, "utf8"));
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

function writeMatrix(sheet, startCell, matrix) {
  const rows = matrix.length;
  const cols = Math.max(...matrix.map((r) => r.length));
  const startMatch = startCell.match(/^([A-Z]+)(\d+)$/);
  const startColName = startMatch[1];
  const startRow = Number(startMatch[2]);
  const startCol = [...startColName].reduce((acc, c) => acc * 26 + c.charCodeAt(0) - 64, 0);
  const endCol = columnName(startCol + cols - 2);
  const range = sheet.getRange(`${startCell}:${endCol}${startRow + rows - 1}`);
  range.values = matrix.map((r) => [...r, ...Array(cols - r.length).fill(null)]);
  return range;
}

function formatTable(sheet, rows, startRow = 1, startCol = 0) {
  if (!rows.length) return;
  const colCount = Math.max(...rows.map((r) => r.length));
  const header = sheet.getRangeByIndexes(startRow - 1, startCol, 1, colCount);
  header.format.font.bold = true;
  header.format.fill.color = "#DDEBE7";
  header.format.wrapText = true;
  const body = sheet.getRangeByIndexes(startRow - 1, startCol, rows.length, colCount);
  body.format.borders.getItem("InsideHorizontal").style = "Continuous";
  body.format.borders.getItem("InsideHorizontal").color = "#E5E7EB";
  body.format.borders.getItem("EdgeBottom").style = "Continuous";
  body.format.borders.getItem("EdgeBottom").color = "#9CA3AF";
  sheet.freezePanes.freezeRows(1);
  for (let c = 0; c < colCount; c++) {
    sheet.getRangeByIndexes(0, c, Math.max(rows.length, 1), 1).format.columnWidthPx = c === 0 ? 220 : 155;
  }
}

const workbook = Workbook.create();
const summary = workbook.worksheets.add("Summary");
summary.showGridLines = false;

summary.getRange("A1:F1").merge();
summary.getRange("A1").values = [["CodeZero Initial Exploration"]];
summary.getRange("A1").format.font.bold = true;
summary.getRange("A1").format.font.size = 18;
summary.getRange("A3:F3").merge();
summary.getRange("A3").values = [["Early read: CCNY has lower route-km intensity than home delivery in the matched Oct-Jan data, but this is not yet a full emissions estimate."]];
summary.getRange("A3").format.wrapText = true;

const routeRows = await readCsv("route_comparison_oct_jan.csv");
const surveyRows = await readCsv("survey_summary.csv");
const ccnyOverviewRows = await readCsv("ccny_overview.csv");
const ccnyWeekRows = await readCsv("ccny_by_week.csv");
const inventoryRows = await readCsv("data_inventory.csv");

const summaryRows = [
  ["Headline metric", "Value"],
  ["CCNY route km per completed customer order", routeRows[1][5]],
  ["Home delivery route km per completed customer order", routeRows[2][5]],
  ["Relative reduction in route-km intensity", `${(100 * (1 - routeRows[1][5] / routeRows[2][5])).toFixed(1)}%`],
  ["CCNY matched orders for distance comparison", routeRows[1][3]],
  ["Survey respondents", surveyRows[1][1]],
  ["Would otherwise travel to IKEA store", surveyRows[4][1]],
  ["Would otherwise choose home delivery", surveyRows[5][1]],
  ["Satisfied or very satisfied", surveyRows[2][1]],
  ["NPS", surveyRows[3][1]]
];
writeMatrix(summary, "A5", summaryRows);
formatTable(summary, summaryRows, 5, 0);
summary.getRange("A16:F19").merge();
summary.getRange("A16").values = [["Important caveats: CCNY route-distance matching currently covers Oct-Jan only. Home delivery divides route-level actual km by completed delivery stops; CCNY divides matched route-level km by customer orders assigned to the route slug. Driving to IKEA store is not yet distance-modelled."]];
summary.getRange("A16").format.wrapText = true;
summary.getRange("A16").format.fill.color = "#FFF7D6";

const sheets = [
  ["Route Comparison", routeRows],
  ["Survey Summary", surveyRows],
  ["CCNY Overview", ccnyOverviewRows],
  ["CCNY by Week", ccnyWeekRows],
  ["Data Inventory", inventoryRows]
];

for (const [name, rows] of sheets) {
  const sheet = workbook.worksheets.add(name);
  sheet.showGridLines = false;
  writeMatrix(sheet, "A1", rows);
  formatTable(sheet, rows, 1, 0);
}

const notes = workbook.worksheets.add("Next Steps");
notes.showGridLines = false;
const nextStepRows = [
  ["Priority", "Next step"],
  [1, "Build an emissions model with explicit assumptions for diesel van, electric van, customer car, electric car, public transport, walking/cycling, and marginal combined-trip allocation."],
  [2, "Add geography: customer postcode or coordinates to pickup point and to relevant IKEA stores to estimate avoided customer kilometres."],
  [3, "Reconcile CCNY route distances after January or identify equivalent route-distance exports for February-April."],
  [4, "Formalize this into an R project with renv, targets, and a parameterized report."]
];
writeMatrix(notes, "A1", nextStepRows);
formatTable(notes, nextStepRows, 1, 0);
notes.getRange("B1:B5").format.columnWidthPx = 760;
notes.getRange("B1:B5").format.wrapText = true;

const errors = await workbook.inspect({
  kind: "match",
  searchTerm: "#REF!|#DIV/0!|#VALUE!|#NAME\\?|#N/A",
  options: { useRegex: true, maxResults: 100 },
  summary: "final formula error scan"
});
console.log(errors.ndjson);

await workbook.render({ sheetName: "Summary", range: "A1:F19", scale: 1 });
const output = await SpreadsheetFile.exportXlsx(workbook);
await output.save(`${outDir}/CodeZero_initial_exploration.xlsx`);
console.log(`Saved ${outDir}/CodeZero_initial_exploration.xlsx`);
