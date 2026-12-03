// ====================================
// 🎨 Build every theme file from themes/palette.json
// ====================================
// The prompt colors go to Powerlevel10k (amr_color), starship ([palettes.amr])
// and oh-my-posh ("palette"), so zsh, bash and PowerShell look the same. The terminal colors become a
// Windows Terminal fragment: a separate file Windows Terminal reads on its own,
// so your settings.json is never edited.
//
// Usage:
//   node scripts/build-themes.mjs           write the files
//   node scripts/build-themes.mjs --check   change nothing; exit 1 if a file is out of date

import { readFileSync, writeFileSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";

const root = join(dirname(fileURLToPath(import.meta.url)), "..");
const check = process.argv.includes("--check");

const withoutComments = (object) =>
  Object.fromEntries(Object.entries(object).filter(([key]) => !key.startsWith("$")));

/** JSON the way the repo stores it: 2 spaces, Nerd Font icons written as \uXXXX. */
export function toJson(value) {
  const text = JSON.stringify(value, null, 2).replace(
    /[-]/g,
    (c) => `\\u${c.charCodeAt(0).toString(16).padStart(4, "0")}`,
  );
  return `${text}\n`;
}

/** starship.toml with its [palettes.amr] table (the last table in the file) replaced. */
export function starshipWithPalette(toml, colors) {
  // The table header on its own line (comments may mention the name too)
  const marker = "[palettes.amr]\n";
  const at = toml.indexOf(`\n${marker}`);
  if (at === -1) throw new Error("starship.toml has no [palettes.amr] table");
  const start = at + 1;
  const rest = toml.slice(start + marker.length);
  if (/^\[/m.test(rest)) throw new Error("[palettes.amr] must be the last table in starship.toml");
  const lines = Object.entries(colors).map(([name, hex]) => `${name} = "${hex}"`);
  return `${toml.slice(0, start)}${marker}${lines.join("\n")}\n`;
}

/** The oh-my-posh theme with its palette replaced, keys in palette.json order. */
export function ompWithPalette(json, colors) {
  const theme = JSON.parse(json);
  theme.palette = { ...colors };
  return toJson(theme);
}

/** zsh/p10k.zsh with the lines between its palette markers replaced. */
export function p10kWithPalette(zsh, colors) {
  const start = "# amr-palette-start\n";
  const end = "# amr-palette-end\n";
  const from = zsh.indexOf(start);
  const to = zsh.indexOf(end);
  if (from === -1 || to < from) throw new Error("zsh/p10k.zsh has no amr-palette-start/end markers");
  const width = Math.max(...Object.keys(colors).map((name) => name.length));
  const lines = Object.entries(colors).map(([name, hex]) => `  ${name.padEnd(width)} '${hex}'`);
  const table = `typeset -gA amr_color=(\n${lines.join("\n")}\n)\n`;
  return `${zsh.slice(0, from + start.length)}${table}${zsh.slice(to)}`;
}

/**
 * A Windows Terminal fragment that adds the color scheme. Pick it in
 * Settings > Defaults > Appearance > Color scheme. Only "schemes" is written:
 * a scheme in a fragment must name itself and set all 16 colors.
 */
export function terminalFragment(terminal) {
  const { name, ...colors } = withoutComments(terminal);
  return toJson({ schemes: [{ name, ...colors }] });
}

export function buildAll(palette, files) {
  const prompt = withoutComments(palette.prompt);
  return {
    "zsh/p10k.zsh": p10kWithPalette(files["zsh/p10k.zsh"], prompt),
    "starship/starship.toml": starshipWithPalette(files["starship/starship.toml"], prompt),
    "oh-my-posh/amr.omp.json": ompWithPalette(files["oh-my-posh/amr.omp.json"], prompt),
    "windows-terminal/amr-rich-github.json": terminalFragment(palette.terminal),
  };
}

function main() {
  const read = (path) => {
    try {
      return readFileSync(join(root, path), "utf8");
    } catch {
      return "";
    }
  };
  const palette = JSON.parse(read("themes/palette.json"));
  const paths = ["zsh/p10k.zsh", "starship/starship.toml", "oh-my-posh/amr.omp.json", "windows-terminal/amr-rich-github.json"];
  const current = Object.fromEntries(paths.map((path) => [path, read(path)]));
  const built = buildAll(palette, current);

  const stale = paths.filter((path) => built[path] !== current[path]);
  if (check) {
    for (const path of stale) console.error(`❌ ${path} is out of date: run node scripts/build-themes.mjs`);
    if (stale.length === 0) console.log("✅ Theme files match themes/palette.json");
    process.exit(stale.length === 0 ? 0 : 1);
  }
  for (const path of stale) {
    writeFileSync(join(root, path), built[path]);
    console.log(`updated ${path}`);
  }
  if (stale.length === 0) console.log("Nothing to update.");
}

if (process.argv[1] && fileURLToPath(import.meta.url) === process.argv[1]) main();
