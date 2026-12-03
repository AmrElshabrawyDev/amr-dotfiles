// Checks that the theme files stay readable and in sync with themes/palette.json.
// Run: node --test tests/

import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { dirname, join } from "node:path";
import { test } from "node:test";
import { fileURLToPath } from "node:url";
import { buildAll } from "../scripts/build-themes.mjs";

const root = join(dirname(fileURLToPath(import.meta.url)), "..");
const read = (path) => readFileSync(join(root, path), "utf8");
const palette = JSON.parse(read("themes/palette.json"));
const { prompt, terminal } = palette;

// WCAG 2 contrast ratio between two #RRGGBB colors (1 to 21)
export function contrast(a, b) {
  const luminance = (hex) => {
    const [r, g, b] = [1, 3, 5].map((i) => {
      const c = parseInt(hex.slice(i, i + 2), 16) / 255;
      return c <= 0.04045 ? c / 12.92 : ((c + 0.055) / 1.055) ** 2.4;
    });
    return 0.2126 * r + 0.7152 * g + 0.0722 * b;
  };
  const [light, dark] = [luminance(a), luminance(b)].sort((x, y) => y - x);
  return (light + 0.05) / (dark + 0.05);
}

test("contrast() matches known values", () => {
  assert.equal(contrast("#000000", "#FFFFFF").toFixed(1), "21.0");
  assert.equal(contrast("#777777", "#FFFFFF").toFixed(2), "4.48");
  assert.equal(contrast("#123456", "#123456"), 1);
});

// Text inside each prompt segment: [text, background], read at 4.5:1 or more
const textPairs = {
  "user and time": ["white", "night"],
  "user name": ["lime", "night"],
  path: ["black", "sky"],
  "python version": ["black", "sky"],
  "git and node": ["ink", "lime"],
  "git with changes": ["ink", "git_changed"],
  "git ahead and behind": ["ink", "git_diverged"],
  "git ahead": ["ink", "git_ahead"],
  "git behind": ["ink", "git_behind"],
  // Not checked: the admin segment on "error" holds only the 🔒 emoji, which
  // draws in its own colors.
};

for (const [label, [text, background]] of Object.entries(textPairs)) {
  test(`prompt text is readable: ${label}`, () => {
    const ratio = contrast(prompt[text], prompt[background]);
    assert.ok(ratio >= 4.5, `${text} on ${background} is ${ratio.toFixed(2)}:1, needs 4.5`);
  });
}

// The green/red chevrons carry meaning (did the last command fail?), so as
// shapes they need 3:1 against the terminal. Segment backgrounds are only
// decoration: the text on them is what must be readable (checked above).
for (const name of ["ok", "error"]) {
  test(`status chevron stands out from the terminal: ${name}`, () => {
    const ratio = contrast(prompt[name], terminal.background);
    assert.ok(ratio >= 3, `${name} on the background is ${ratio.toFixed(2)}:1, needs 3`);
  });
}

// Terminal text colors: 4.5:1 on the background. black is the background itself
// (as in the VS Code theme), and brightBlack is for dim hints, so 3:1.
const ansi = ["red", "green", "yellow", "blue", "purple", "cyan", "white", "brightRed", "brightGreen",
  "brightYellow", "brightBlue", "brightPurple", "brightCyan", "brightWhite", "foreground"];
for (const name of ansi) {
  test(`terminal color is readable: ${name}`, () => {
    const ratio = contrast(terminal[name], terminal.background);
    assert.ok(ratio >= 4.5, `${name} is ${ratio.toFixed(2)}:1, needs 4.5`);
  });
}
test("terminal dim color is readable: brightBlack", () => {
  const ratio = contrast(terminal.brightBlack, terminal.background);
  assert.ok(ratio >= 3, `brightBlack is ${ratio.toFixed(2)}:1, needs 3`);
});

test("zsh comment and suggestion grays are readable", () => {
  // 85-colors.zsh: comments fg=244 (#808080), suggestions fg=243 (#767676)
  for (const [gray, hex] of [[244, "#808080"], [243, "#767676"]]) {
    const ratio = contrast(hex, terminal.background);
    assert.ok(ratio >= 3, `color ${gray} is ${ratio.toFixed(2)}:1, needs 3`);
  }
});

test("theme files match palette.json (run node scripts/build-themes.mjs)", () => {
  const paths = ["zsh/p10k.zsh", "starship/starship.toml", "oh-my-posh/amr.omp.json", "windows-terminal/amr-rich-github.json"];
  const current = Object.fromEntries(paths.map((path) => [path, read(path)]));
  const built = buildAll(palette, current);
  for (const path of paths) assert.equal(current[path], built[path], `${path} is out of date`);
});

test("oh-my-posh uses palette names, never its own hex colors", () => {
  const theme = JSON.parse(read("oh-my-posh/amr.omp.json"));
  delete theme.palette;
  const stray = JSON.stringify(theme).match(/#[0-9A-Fa-f]{3,8}\b/g);
  assert.equal(stray, null, `colors outside the palette: ${stray}`);
  const names = new Set(JSON.stringify(theme).match(/p:[a-z_]+/g));
  for (const name of names) assert.ok(name.slice(2) in prompt, `${name} is not in palette.json`);
});

test("starship uses palette names, never its own hex colors", () => {
  const toml = read("starship/starship.toml");
  // The table itself, at the start of a line (the header comment names it too)
  const body = toml.slice(0, toml.indexOf("\n[palettes.amr]\n"));
  const stray = body.replace(/^\s*#.*$/gm, "").match(/#[0-9A-Fa-f]{6}\b/g);
  assert.equal(stray, null, `colors outside the palette: ${stray}`);
  const used = new Set([...body.matchAll(/\b(?:fg|bg):([a-z_]+)/g)].map((m) => m[1]));
  for (const name of used) assert.ok(name in prompt, `${name} is not in palette.json`);
});

test("Powerlevel10k uses palette names, never its own hex colors", () => {
  const zsh = read("zsh/p10k.zsh");
  const body = zsh.slice(0, zsh.indexOf("# amr-palette-start")) + zsh.slice(zsh.indexOf("# amr-palette-end"));
  const stray = body.replace(/^\s*#.*$/gm, "").match(/#[0-9A-Fa-f]{6}\b/g);
  assert.equal(stray, null, `colors outside the palette: ${stray}`);
  const used = new Set([
    ...[...body.matchAll(/amr_color\[([a-z_]+)\]/g)].map((m) => m[1]),
    ...[...body.matchAll(/_amr_(?:left|right)_shape \$?([a-z_]+)/g)].map((m) => m[1]).filter((n) => n !== "bg"),
    ...[...body.matchAll(/\bbg=([a-z_]+)/g)].map((m) => m[1]),
  ]);
  for (const name of used) assert.ok(name in prompt, `${name} is not in palette.json`);
});

test("the Windows Terminal scheme sets all 16 colors (fragments require it)", () => {
  const { schemes } = JSON.parse(read("windows-terminal/amr-rich-github.json"));
  const names = ["black", "red", "green", "yellow", "blue", "purple", "cyan", "white"];
  const all = [...names, ...names.map((n) => `bright${n[0].toUpperCase()}${n.slice(1)}`)];
  for (const name of [...all, "name", "background", "foreground"]) {
    assert.ok(schemes[0][name], `missing ${name}`);
  }
});
