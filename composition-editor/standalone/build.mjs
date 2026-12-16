// Standalone client build: Bun.build with @hatch/space-sdk imports
// redirected to local shims, plus Tailwind CLI for theme.css.
// The Space sources under ../client are used unmodified.
import { $ } from "bun";
import { mkdir, writeFile } from "node:fs/promises";
import path from "node:path";
import { fileURLToPath } from "node:url";

const here = path.dirname(fileURLToPath(import.meta.url));
const root = path.dirname(here); // composition-editor/
const dist = path.join(here, "dist");

const shimPlugin = {
  name: "space-sdk-shims",
  setup(build) {
    // Bare imports from ../client/src must resolve against standalone's
    // node_modules (the Space tree has none outside Muse).
    build.onResolve({ filter: /^(react|react-dom|@tanstack\/react-query)(\/.*)?$/ }, (args) => ({
      path: Bun.resolveSync(args.path, here),
    }));
    build.onResolve({ filter: /^@hatch\/space-sdk\/client$/ }, () => ({
      path: path.join(here, "src/shims/client.tsx"),
    }));
    build.onResolve({ filter: /^@hatch\/space-sdk\/fields$/ }, () => ({
      path: path.join(here, "src/shims/fields.ts"),
    }));
    // App.tsx imports actionFields as a build-time macro; macro resolution
    // bypasses onResolve, so strip the macro attribute and let the shim
    // above serve it as a plain module.
    build.onLoad({ filter: /client\/src\/App\.tsx$/ }, async (args) => {
      const text = await Bun.file(args.path).text();
      return {
        contents: text.replace(' with { type: "macro" }', ""),
        loader: "tsx",
      };
    });
  },
};

await mkdir(dist, { recursive: true });

const result = await Bun.build({
  entrypoints: [path.join(here, "src/main.tsx")],
  outdir: dist,
  target: "browser",
  minify: true,
  define: { "process.env.NODE_ENV": '"production"' },
  plugins: [shimPlugin],
});
if (!result.success) {
  for (const log of result.logs) console.error(log);
  process.exit(1);
}

// Tailwind: compile the Space theme.css. Its @imports must resolve against
// standalone/node_modules, so generate a wrapper input inside standalone/
// that re-declares the imports, points @source at the Space client, and
// inlines the rest of theme.css verbatim.
const theme = await Bun.file(path.join(root, "client/src/theme.css")).text();
const themeBody = theme
  .replace('@import "tailwindcss";', "")
  .replace('@import "tailwindcss-safe-area";', "");
const themeInput = path.join(dist, ".theme-input.css");
await writeFile(
  themeInput,
  `@import "tailwindcss";\n@import "tailwindcss-safe-area";\n@source "../../client/src";\n${themeBody}`,
);
await $`${path.join(here, "node_modules/.bin/tailwindcss")} -i ${themeInput} -o ${path.join(dist, "theme.css")}`.cwd(here);

await writeFile(
  path.join(dist, "index.html"),
  `<!doctype html>
<html lang="ja">
  <head>
    <meta charset="utf-8" />
    <meta name="viewport" content="width=device-width, initial-scale=1, viewport-fit=cover" />
    <meta name="color-scheme" content="light dark" />
    <link rel="icon" href="data:," />
    <title>作曲エディタ</title>
    <link rel="stylesheet" href="./theme.css" />
  </head>
  <body>
    <div id="root"></div>
    <script src="./main.js" type="module"></script>
  </body>
</html>
`,
);

console.log("built standalone/dist (main.js, theme.css, index.html)");
