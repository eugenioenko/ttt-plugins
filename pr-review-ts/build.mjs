import ts from "typescript";
import tstl from "typescript-to-lua";
import { mkdirSync, readFileSync, renameSync, writeFileSync, watch } from "node:fs";
import { dirname, resolve, relative, sep } from "node:path";

function atomicWrite(path, text) {
  mkdirSync(dirname(path), { recursive: true });
  const temporary = `${path}.${process.pid}.tmp`;
  writeFileSync(temporary, text);
  renameSync(temporary, path);
}
function build() {
  try {
    const manifestText = readFileSync("plugin.ttt.json", "utf8");
    const manifest = JSON.parse(manifestText);
    if (!/^[a-z0-9]+(?:-[a-z0-9]+)*$/.test(manifest.name) || manifest.entry !== "init.lua" || manifest.api !== 1) {
      throw new Error("Expected a kebab-case plugin name, entry init.lua, and api 1");
    }
    const files = [];
    const result = tstl.transpileProject(resolve("tsconfig.json"), undefined, (path, text) => files.push({ path, text }));
    if (result.diagnostics.length > 0) {
      console.error(ts.formatDiagnosticsWithColorAndContext(result.diagnostics, {
        getCanonicalFileName: path => path, getCurrentDirectory: () => process.cwd(), getNewLine: () => "\n",
      }));
      return false;
    }
    if (result.emitSkipped || files.length !== 1 || !files[0].path.endsWith("init.lua")) {
      throw new Error("Expected one complete init.lua bundle; check luaBundle and luaBundleEntry");
    }
    const output = files[0];
    atomicWrite(output.path, output.text);
    const manifestPath = resolve(dirname(output.path), "plugin.ttt.json");
    if (manifestPath !== resolve("plugin.ttt.json")) atomicWrite(manifestPath, manifestText);
    console.log(`Built ${relative(process.cwd(), output.path)}`);
    return true;
  } catch (error) { console.error(error.message); return false; }
}
if (process.argv.includes("--watch")) {
  let timer;
  const watcher = watch(".", { recursive: true }, (_, filename) => {
    if (!filename) return;
    const parts = filename.split(sep);
    if (parts.some(part => ["node_modules", "dist", ".git", ".test-build", "artifacts"].includes(part))) return;
    if (!/\.(tsx?|json|mjs)$/.test(filename)) return;
    clearTimeout(timer);
    timer = setTimeout(build, 80);
  });
  watcher.on("error", error => { console.error(error.message); process.exitCode = 1; watcher.close(); });
  for (const signal of ["SIGINT", "SIGTERM"]) process.on(signal, () => { clearTimeout(timer); watcher.close(); });
  build();
  console.log("Watching TypeScript, JSX, configuration, and manifest files. Reload the plugin after a successful build.");
} else if (!build()) process.exitCode = 1;
