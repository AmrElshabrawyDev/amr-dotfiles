// Checks that the theme files stay readable and in sync with themes/palette.json.
// Run: pnpm test

import { describe, expect, test } from "vitest";
import { THEME_FILES, buildAll, readPalette, readRepoFile } from "../scripts/build-themes.ts";
import { contrast } from "../scripts/contrast.ts";

const { prompt, terminal } = readPalette();

/** The first capture group of every match of `pattern` in `text`. */
function captures(text: string, pattern: RegExp): string[] {
  return [...text.matchAll(pattern)].flatMap((match) => (match[1] === undefined ? [] : [match[1]]));
}

/** A palette color that must exist (fails the test with its name if it does not). */
function color(colors: Record<string, string>, name: string): string {
  const value = colors[name];
  if (value === undefined) throw new Error(`${name} is not in palette.json`);
  return value;
}

describe("contrast()", () => {
  test("matches known values", () => {
    expect(contrast("#000000", "#FFFFFF").toFixed(1)).toBe("21.0");
    expect(contrast("#777777", "#FFFFFF").toFixed(2)).toBe("4.48");
    expect(contrast("#123456", "#123456")).toBe(1);
  });

  test("refuses a color that is not #RRGGBB", () => {
    expect(() => contrast("#FFF", "#000000")).toThrow("not a #RRGGBB color");
  });
});

describe("prompt text is readable (4.5:1)", () => {
  // [text, background] inside each segment. Not checked: the admin segment on
  // "error" holds only the 🔒 emoji, which draws in its own colors.
  const pairs: Record<string, [string, string]> = {
    "user and time": ["white", "night"],
    "user name": ["lime", "night"],
    path: ["black", "sky"],
    "python version": ["black", "sky"],
    "git and node": ["ink", "lime"],
    "git with changes": ["ink", "git_changed"],
    "git ahead and behind": ["ink", "git_diverged"],
    "git ahead": ["ink", "git_ahead"],
    "git behind": ["ink", "git_behind"],
  };
  for (const [label, [text, background]] of Object.entries(pairs)) {
    test(label, () => {
      const ratio = contrast(color(prompt, text), color(prompt, background));
      expect(ratio, `${text} on ${background} is ${ratio.toFixed(2)}:1`).toBeGreaterThanOrEqual(4.5);
    });
  }
});

describe("status chevrons stand out from the terminal (3:1)", () => {
  // They carry meaning (did the last command fail?). Segment backgrounds are
  // only decoration: the text on them is what must be readable (checked above).
  for (const name of ["ok", "error"]) {
    test(name, () => {
      const ratio = contrast(color(prompt, name), color(terminal, "background"));
      expect(ratio, `${name} on the background is ${ratio.toFixed(2)}:1`).toBeGreaterThanOrEqual(3);
    });
  }
});

describe("terminal colors are readable", () => {
  // black is the background itself (as in the VS Code theme); brightBlack is
  // for dim hints, so 3:1.
  const text = [
    "red",
    "green",
    "yellow",
    "blue",
    "purple",
    "cyan",
    "white",
    "brightRed",
    "brightGreen",
    "brightYellow",
    "brightBlue",
    "brightPurple",
    "brightCyan",
    "brightWhite",
    "foreground",
  ];
  for (const name of text) {
    test(`${name} (4.5:1)`, () => {
      const ratio = contrast(color(terminal, name), color(terminal, "background"));
      expect(ratio, `${name} is ${ratio.toFixed(2)}:1`).toBeGreaterThanOrEqual(4.5);
    });
  }
  test("brightBlack (3:1)", () => {
    const ratio = contrast(color(terminal, "brightBlack"), color(terminal, "background"));
    expect(ratio, `brightBlack is ${ratio.toFixed(2)}:1`).toBeGreaterThanOrEqual(3);
  });
  test("zsh comment and suggestion grays (3:1)", () => {
    // zsh/conf.d/85-colors.zsh: comments fg=244 (#808080), suggestions fg=243 (#767676)
    for (const [gray, hex] of [
      ["244", "#808080"],
      ["243", "#767676"],
    ] as const) {
      const ratio = contrast(hex, color(terminal, "background"));
      expect(ratio, `color ${gray} is ${ratio.toFixed(2)}:1`).toBeGreaterThanOrEqual(3);
    }
  });
});

describe("theme files", () => {
  test("match palette.json (run pnpm build)", () => {
    const current = Object.fromEntries(THEME_FILES.map((path) => [path, readRepoFile(path)])) as Record<
      (typeof THEME_FILES)[number],
      string
    >;
    const built = buildAll(readPalette(), current);
    for (const path of THEME_FILES) expect(current[path], `${path} is out of date`).toBe(built[path]);
  });

  test("oh-my-posh uses palette names, never its own hex colors", () => {
    const theme = JSON.parse(readRepoFile("oh-my-posh/amr.omp.json")) as Record<string, unknown>;
    delete theme.palette;
    const text = JSON.stringify(theme);
    expect(text.match(/#[0-9A-Fa-f]{3,8}\b/g), "colors outside the palette").toBeNull();
    for (const name of new Set(text.match(/p:[a-z_]+/g))) {
      expect(prompt, `${name} is not in palette.json`).toHaveProperty(name.slice(2));
    }
  });

  test("starship uses palette names, never its own hex colors", () => {
    const toml = readRepoFile("starship/starship.toml");
    // The table itself, at the start of a line (the header comment names it too)
    const body = toml.slice(0, toml.indexOf("\n[palettes.amr]\n"));
    expect(body.replace(/^\s*#.*$/gm, "").match(/#[0-9A-Fa-f]{6}\b/g), "colors outside the palette").toBeNull();
    for (const name of new Set(captures(body, /\b(?:fg|bg):([a-z_]+)/g))) {
      expect(prompt, `${name} is not in palette.json`).toHaveProperty(name);
    }
  });

  test("Powerlevel10k uses palette names, never its own hex colors", () => {
    const zsh = readRepoFile("zsh/p10k.zsh");
    const body = zsh.slice(0, zsh.indexOf("# amr-palette-start")) + zsh.slice(zsh.indexOf("# amr-palette-end"));
    expect(body.replace(/^\s*#.*$/gm, "").match(/#[0-9A-Fa-f]{6}\b/g), "colors outside the palette").toBeNull();
    const used = [
      ...captures(body, /_amr_color\[([a-z_]+)\]/g),
      ...captures(body, /_amr_(?:left|right)_shape \$?([a-z_]+)/g).filter((name) => name !== "bg"),
      ...captures(body, /\bbg=([a-z_]+)/g),
    ];
    for (const name of new Set(used)) {
      expect(prompt, `${name} is not in palette.json`).toHaveProperty(name);
    }
  });

  test("the Windows Terminal scheme sets all 16 colors (fragments require it)", () => {
    const { schemes } = JSON.parse(readRepoFile("windows-terminal/amr-rich-github.json")) as {
      schemes: Record<string, string>[];
    };
    const names = ["black", "red", "green", "yellow", "blue", "purple", "cyan", "white"];
    const all = [...names, ...names.map((n) => `bright${n.charAt(0).toUpperCase()}${n.slice(1)}`)];
    for (const name of [...all, "name", "background", "foreground"]) {
      expect(schemes[0]?.[name], `missing ${name}`).toBeTruthy();
    }
  });
});

describe("fastfetch", () => {
  interface Module {
    type: string;
    format?: string;
  }
  interface Config {
    logo: { source?: string; color: Record<string, string> };
    display: { color: Record<string, string>; percent: { color: Record<string, string> } };
    modules: (string | Module)[];
  }
  // JSONC: the files start with // comment lines
  const read = (file: string) => JSON.parse(readRepoFile(file).replace(/^\/\/.*$/gm, "")) as Config;
  const files = ["fastfetch/config.jsonc", "fastfetch/windows.jsonc"];

  describe.each(files)("%s", (file) => {
    const config = read(file);
    const { color: display, percent } = config.display;

    test.each(["keys", "title", "output"])("%s text is readable (4.5:1)", (name) => {
      const ratio = contrast(color(display, name), color(terminal, "background"));
      expect(ratio, `${name} is ${ratio.toFixed(2)}:1`).toBeGreaterThanOrEqual(4.5);
    });

    test.each(["green", "yellow", "red"])("the %s usage percent is readable (4.5:1)", (name) => {
      const ratio = contrast(color(percent.color, name), color(terminal, "background"));
      expect(ratio, `${name} is ${ratio.toFixed(2)}:1`).toBeGreaterThanOrEqual(4.5);
    });

    test("the logo stands out from the terminal (3:1)", () => {
      for (const [n, hex] of Object.entries(config.logo.color)) {
        const ratio = contrast(hex, color(terminal, "background"));
        expect(ratio, `logo color ${n} is ${ratio.toFixed(2)}:1`).toBeGreaterThanOrEqual(3);
      }
    });

    test("shows nothing private (screenshots of it get shared)", () => {
      const modules = config.modules.map((m) => (typeof m === "string" ? { type: m } : m));
      const types = modules.map((m) => m.type.toLowerCase());
      for (const name of ["localip", "publicip", "wifi", "weather", "dns", "users", "host"]) {
        expect(types, `the ${name} module`).not.toContain(name);
      }
      // The title shows the user name only, never the computer's name
      const title = modules.find((m) => m.type === "title");
      expect(title?.format).toBe("{user-name-colored}");
    });
  });

  test("on Windows: the classic flag in the prompt's four colors", () => {
    const { logo } = read("fastfetch/windows.jsonc");
    expect(logo.source).toBe("Windows");
    expect(logo.color).toEqual({
      "1": color(prompt, "error"),
      "2": color(prompt, "ok"),
      "3": color(prompt, "sky"),
      "4": color(prompt, "lime"),
    });
  });

  test("both files show the same lines in the same colors (only the logo differs)", () => {
    const [main, windows] = files.map(read) as [Config, Config];
    expect(windows.display).toEqual(main.display);
    expect(windows.modules).toEqual(main.modules);
  });
});
