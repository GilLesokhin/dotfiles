// The Zed button: opens the current tab's working folder in Zed. A folder in WSL is opened with
// `zed --wsl <distro>`; the distro's own spelling comes from WSL, as Herdr's name may differ in case.
import { exec, focused, panes, spaces, notify } from "herdr";

// The focused terminal's folder, else another terminal's in the same tab, else the space's.
export function workingFolder() {
  const space = spaces().find(s => s.active);
  const tab = space?.tabs.find(c => c.active)?.id;
  const here = panes().filter(p => p.tab === tab && p.cwd);
  const now = focused();
  const path = (now?.tab === tab && now?.cwd) || here.find(p => p.focused)?.cwd || here[0]?.cwd || space?.folder;
  return path ? { path, machine: space.machine ?? null } : null;
}

async function wslDistro(machine) {
  const r = await exec("powershell.exe", ["-NoProfile", "-NonInteractive", "-Command", "$env:WSL_UTF8 = '1'; wsl.exe --list --quiet"]);
  return r.stdout.replace(/\0/g, "").split(/\r?\n/).map(s => s.trim()).find(s => s && s.toLowerCase() === machine.toLowerCase());
}

export async function openInZed(folder = workingFolder()) {
  const fail = body => notify({ title: "Couldn't open Zed", body, level: "error" });
  if (!folder) return fail("This tab has no folder");
  try {
    let args = [folder.path];
    if (folder.machine) {
      const distro = await wslDistro(folder.machine);
      if (!distro) return fail(`${folder.machine} isn't a WSL system on this computer`);
      args = ["--wsl", distro, folder.path];
    }
    const r = await exec("zed", args);
    if (r.code !== 0) fail(r.stderr.trim() || `Zed exited with code ${r.code}`);
  } catch (e) { fail(String(e?.message ?? e)); }
}
