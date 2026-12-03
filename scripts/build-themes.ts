// ====================================
// 🎨 Build every theme file from themes/palette.json
// ====================================
// The prompt colors go to Powerlevel10k (_amr_color), starship ([palettes.amr])
// and oh-my-posh ("palette"), so zsh, bash and PowerShell look the same. The
// terminal colors become a Windows Terminal fragment: a separate file Windows
// Terminal reads on its own, so your settings.json is never edited. Both go to
// fastfetch's config (the system info shown next to the OS logo).
//
// Node.js runs this file as it is (it strips the types), so there is no build step.
// Usage:
//   pnpm build          write the files
//   pnpm build --check  change nothing; exit 1 if a file is out of date

import { mkdirSync, readFileSync, writeFileSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";

/** Color names to "#RRGGBB" values. Keys starting with "$" are comments. */
export type Colors = Record<string, string>;

export interface Palette {
  prompt: Colors;
  terminal: Colors;
}

/** The files the build reads and writes, by path in the repo. */
export const THEME_FILES = [
  "zsh/p10k.zsh",
  "starship/starship.toml",
  "oh-my-posh/amr.omp.json",
  "windows-terminal/amr-rich-github.json",
  "fastfetch/config.jsonc",
  "fastfetch/windows.jsonc",
] as const;

export type ThemeFile = (typeof THEME_FILES)[number];
export type ThemeFiles = Record<ThemeFile, string>;

const withoutComments = (colors: Colors): Colors =>
  Object.fromEntries(Object.entries(colors).filter(([key]) => !key.startsWith("$")));

/** JSON the way the repo stores it: 2 spaces, Nerd Font icons written as \uXXXX. */
export function toJson(value: unknown): string {
  const text = JSON.stringify(value, null, 2).replace(
    /[-]/g,
    (c) => `\\u${c.charCodeAt(0).toString(16).padStart(4, "0")}`,
  );
  return `${text}\n`;
}

/** starship.toml with its [palettes.amr] table (the last table in the file) replaced. */
export function starshipWithPalette(toml: string, colors: Colors): string {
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
export function ompWithPalette(json: string, colors: Colors): string {
  const theme = JSON.parse(json) as Record<string, unknown>;
  theme.palette = { ...colors };
  return toJson(theme);
}

/** zsh/p10k.zsh with the lines between its palette markers replaced. */
export function p10kWithPalette(zsh: string, colors: Colors): string {
  const start = "# amr-palette-start\n";
  const end = "# amr-palette-end\n";
  const from = zsh.indexOf(start);
  const to = zsh.indexOf(end);
  if (from === -1 || to < from) throw new Error("zsh/p10k.zsh has no amr-palette-start/end markers");
  const width = Math.max(...Object.keys(colors).map((name) => name.length));
  const lines = Object.entries(colors).map(([name, hex]) => `  ${name.padEnd(width)} '${hex}'`);
  const table = `typeset -gA _amr_color=(\n${lines.join("\n")}\n)\n`;
  return `${zsh.slice(0, from + start.length)}${table}${zsh.slice(to)}`;
}

/**
 * A Windows Terminal fragment that adds the color scheme. Pick it in
 * Settings > Defaults > Appearance > Color scheme. Only "schemes" is written:
 * a scheme in a fragment must name itself and set all 16 colors.
 */
export function terminalFragment(terminal: Colors): string {
  const { name, ...colors } = withoutComments(terminal);
  if (!name) throw new Error('the terminal palette needs a "name"');
  return toJson({ schemes: [{ name, ...colors }] });
}

/** A palette color that must exist. */
function pick(colors: Colors, name: string): string {
  const value = colors[name];
  if (value === undefined) throw new Error(`"${name}" is missing from palette.json`);
  return value;
}

/**
 * fastfetch's config, written whole from the palette. The lines it shows are
 * listed here; each one names the module that reads it. Left out on purpose,
 * because a screenshot of it is often shared: the computer's name (the title
 * shows the user name only), IP addresses, Wi-Fi and the location.
 *
 * "default" keeps the system's own logo, drawn in sky and lime. "windows" is
 * the same config with the classic Windows flag, its four panes in the
 * prompt's four colors (fastfetch's "Windows" logo). The `fastfetch` command
 * reads windows.jsonc on Windows only.
 */
export function fastfetchConfig(palette: Palette, logo: "default" | "windows" = "default"): string {
  const p = (name: string) => pick(palette.prompt, name);
  const t = (name: string) => pick(palette.terminal, name);
  const config = {
    $schema: "https://github.com/fastfetch-cli/fastfetch/raw/dev/doc/json_schema.json",
    logo:
      logo === "windows"
        ? {
            source: "Windows",
            color: { "1": p("error"), "2": p("ok"), "3": p("sky"), "4": p("lime") },
            padding: { right: 3 },
          }
        : { color: { "1": p("sky"), "2": p("lime") }, padding: { right: 3 } },
    display: {
      separator: "  ",
      color: { keys: p("ok"), title: p("lime"), output: t("foreground"), separator: p("sky") },
      key: { type: "both", width: 14 },
      percent: { type: 3, color: { green: t("green"), yellow: t("yellow"), red: t("red") } },
      bar: { width: 10 },
    },
    modules: [
      { type: "title", format: "{user-name-colored}" },
      { type: "separator", string: "\u2500", outputColor: p("sky") },
      { type: "os", key: "OS" },
      { type: "uptime", key: "Uptime" },
      { type: "packages", key: "Packages" },
      { type: "shell", key: "Shell" },
      { type: "terminal", key: "Terminal" },
      { type: "terminalfont", key: "Font" },
      { type: "cpu", key: "CPU" },
      { type: "gpu", key: "GPU" },
      { type: "memory", key: "Memory" },
      { type: "disk", key: "Disk" },
      "break",
      { type: "colors", symbol: "circle" },
    ],
  };
  const header = [
    "// fastfetch: system info next to the OS logo, in the amr-dotfiles colors.",
    "// Made by `pnpm build` from themes/palette.json: change the colors there, and",
    "// the lines in scripts/build-themes.ts (fastfetchConfig).",
    logo === "windows"
      ? "// The `fastfetch` command in zsh, bash and PowerShell reads this file on Windows;"
      : "// The `fastfetch` command in zsh, bash and PowerShell reads this file (windows.jsonc on Windows);",
    "// `command fastfetch` (zsh, bash) runs it with your own config instead.",
  ];
  return `${header.join("\n")}\n${toJson(config)}`;
}

/** Every theme file as it should be, given the palette and the files as they are. */
export function buildAll(palette: Palette, files: ThemeFiles): ThemeFiles {
  const prompt = withoutComments(palette.prompt);
  return {
    "zsh/p10k.zsh": p10kWithPalette(files["zsh/p10k.zsh"], prompt),
    "starship/starship.toml": starshipWithPalette(files["starship/starship.toml"], prompt),
    "oh-my-posh/amr.omp.json": ompWithPalette(files["oh-my-posh/amr.omp.json"], prompt),
    "windows-terminal/amr-rich-github.json": terminalFragment(palette.terminal),
    "fastfetch/config.jsonc": fastfetchConfig(palette),
    "fastfetch/windows.jsonc": fastfetchConfig(palette, "windows"),
  };
}

const root = join(dirname(fileURLToPath(import.meta.url)), "..");

/** A repo file's text; a missing file reads as empty, so the build creates it. */
export function readRepoFile(path: string): string {
  try {
    return readFileSync(join(root, path), "utf8");
  } catch {
    return "";
  }
}

export function readPalette(): Palette {
  return JSON.parse(readRepoFile("themes/palette.json")) as Palette;
}

function main(): void {
  const check = process.argv.includes("--check");
  const current = Object.fromEntries(THEME_FILES.map((path) => [path, readRepoFile(path)])) as ThemeFiles;
  const built = buildAll(readPalette(), current);
  const stale = THEME_FILES.filter((path) => built[path] !== current[path]);

  if (check) {
    for (const path of stale) console.error(`❌ ${path} is out of date: run pnpm build`);
    if (stale.length === 0) console.log("✅ Theme files match themes/palette.json");
    process.exit(stale.length === 0 ? 0 : 1);
  }
  for (const path of stale) {
    mkdirSync(dirname(join(root, path)), { recursive: true });
    writeFileSync(join(root, path), built[path]);
    console.log(`updated ${path}`);
  }
  if (stale.length === 0) console.log("Nothing to update.");
}

if (process.argv[1] && fileURLToPath(import.meta.url) === process.argv[1]) main();
