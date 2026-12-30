import { items } from "./builder.js";
import { attach } from "./media.js";
import { build } from "./image.js";
function engine() {
  if (window.V86) return Promise.resolve();
  return new Promise((resolve, reject) => {
    const script = document.createElement("script");
    script.src = "/libv86.js";
    script.onload = resolve;
    script.onerror = () => reject(Error("Emulator unavailable"));
    document.head.append(script);
  });
}
export async function preview(recipe, dialog, modal, download) {
  const config = structuredClone(recipe);
  modal(
    "Boot in browser",
    `<p class="mb-3">x86 · 512 MiB · isolated console. Enter root at login. Desktop and extra packages require network access outside this preview.</p>
 <div id="display" tabindex="0"><div></div><canvas style="display:none"></canvas></div>
 <p id="progress" role="status">Preparing 50 MiB boot disk…</p>
 <div class="row flex-wrap mt-4" id="controls" hidden><button class="btn" id="pause">Pause</button><button class="btn" id="reset">Restart</button><button class="btn" id="enter">Type root</button><button class="btn" id="saveiso">Download x86 ISO</button></div>`,
  );
  dialog.classList.add("machine");
  const screen = dialog.querySelector("#display"),
    status = dialog.querySelector("#progress");
  let vm,
    closed = false;
  const abort = new AbortController();
  dialog.addEventListener(
    "close",
    () => {
      closed = true;
      abort.abort();
      vm?.destroy();
      dialog.classList.remove("machine");
    },
    { once: true },
  );
  try {
    const [buf] = await Promise.all([
      fetch("/x86.iso", { signal: abort.signal }).then((r) => r.arrayBuffer()),
      engine(),
    ]);
    const iso = await attach(await build(buf, config, true), items.slice());
    if (closed) return;
    status.textContent = "Starting BIOS…";
    // Kernel and initramfs extents belong to the checksum-locked Alpine x86 image.
    vm = new window.V86({
      wasm_path: "/v86.wasm",
      bios: { url: "/seabios.bin" },
      vga_bios: { url: "/vgabios.bin" },
      memory_size: 512 * 1024 * 1024,
      vga_memory_size: 8 * 1024 * 1024,
      screen_container: screen,
      cdrom: { buffer: iso.slice().buffer },
      autostart: true,
      disable_mouse: true,
      bzimage: {
        buffer: iso.slice(21089 * 2048, 21089 * 2048 + 7700992).buffer,
      },
      initrd: { buffer: iso.slice(8619 * 2048, 8619 * 2048 + 7598451).buffer },
      cmdline:
        "init=/etc/quantz-preview.start modules=loop,squashfs,sd-mod,usb-storage console=ttyS0 console=tty0 nomodeset noapic acpi=off nokaslr earlyprintk=serial",
    });
    let line = "";
    vm.add_listener("serial0-output-byte", (x) => {
      if (x === 10) {
        if (line.includes("Linux version"))
          status.textContent = "Starting the Linux kernel…";
        if (line.includes("Unpacking initramfs"))
          status.textContent = "Unpacking the initial filesystem…";
        if (line.includes("Mounting boot media"))
          status.textContent = "Mounting your custom ISO…";
        if (line.includes("Installing packages"))
          status.textContent = "Installing the Alpine base system…";
        if (line.includes("Quantz ready"))
          status.textContent = "Running · click the display to type";
        line = "";
      } else line += String.fromCharCode(x);
    });
    vm.add_listener("emulator-ready", () => {
      status.textContent = "Booting · emulation may take a few minutes";
      dialog.querySelector("#controls").hidden = false;
      screen.focus();
    });
    vm.add_listener(
      "download-error",
      () =>
        (status.textContent =
          "Failed to load firmware. Reopen the preview to retry."),
    );
    screen.onfocus = () => vm.keyboard_set_status(true);
    screen.onblur = () => vm.keyboard_set_status(false);
    dialog.querySelector("#pause").onclick = async (e) => {
      if (vm.is_running()) {
        await vm.stop();
        e.target.textContent = "Resume";
        status.textContent = "Paused";
      } else {
        vm.run();
        e.target.textContent = "Pause";
        status.textContent = "Running";
        screen.focus();
      }
    };
    dialog.querySelector("#reset").onclick = () => {
      vm.restart();
      vm.run();
      dialog.querySelector("#pause").textContent = "Pause";
      status.textContent = "Restarting";
      screen.focus();
    };
    dialog.querySelector("#enter").onclick = () => {
      screen.focus();
      vm.keyboard_send_text("root\n");
    };
    dialog.querySelector("#saveiso").onclick = () =>
      download(iso, config.host + "-x86.iso");
  } catch (e) {
    if (!closed) throw e;
  }
}
