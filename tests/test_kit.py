import json
import os
import subprocess
import tempfile
import unittest
import xml.etree.ElementTree as ET
from pathlib import Path

REPO_ROOT = Path(__file__).resolve().parents[1]


class UbuntuWorkstationKitTests(unittest.TestCase):
    def run_cmd(self, args, env_home=None, extra_env=None):
        env = os.environ.copy()
        if env_home is not None:
            env["HOME"] = str(env_home)
        if extra_env:
            env.update(extra_env)
        return subprocess.run(
            args,
            cwd=str(REPO_ROOT),
            env=env,
            capture_output=True,
            text=True,
            check=False,
        )

    def test_static_configs_are_valid_xml_and_json(self):
        # Validate fontconfig XML and dynamic wallpaper XML template
        ET.parse(REPO_ROOT / "modules/fonts-ime/fonts.conf")
        ET.parse(REPO_ROOT / "modules/gnome-blur/sunset-dynamic.xml.tmpl")
        # Validate coc-settings.json
        coc = json.loads((REPO_ROOT / "modules/vim9-frosted/coc-settings.json").read_text(encoding="utf-8"))
        self.assertTrue(coc["hover.floatConfig"]["rounded"])
        self.assertTrue(coc["suggest.floatConfig"]["border"])

    def test_dry_run_makes_no_changes(self):
        with tempfile.TemporaryDirectory() as tmp:
            res = self.run_cmd(["bash", "apply.sh", "--dry-run"], env_home=tmp)
            self.assertEqual(res.returncode, 0, res.stderr)
            self.assertIn("[dry-run] Completed preview", res.stdout)
            self.assertEqual(list(Path(tmp).iterdir()), [])

    def test_vim9_frosted_idempotent_apply_and_restore(self):
        with tempfile.TemporaryDirectory() as tmp:
            home = Path(tmp)
            cfg = home / ".vimrc.custom.config"
            cfg.write_text('" user pre-existing line\nset tabstop=4\n', encoding="utf-8")

            res1 = self.run_cmd(["bash", "apply.sh", "--only", "vim9-frosted"], env_home=home)
            self.assertEqual(res1.returncode, 0, res1.stderr)
            content1 = cfg.read_text(encoding="utf-8")
            self.assertIn("user pre-existing line", content1)
            self.assertIn("colorscheme catppuccin_mocha", content1)
            self.assertTrue((home / ".vim/coc-settings.json").is_file())

            # Second run should replace marked block idempotently without duplicating it
            res2 = self.run_cmd(["bash", "apply.sh", "--only", "vim9-frosted"], env_home=home)
            self.assertEqual(res2.returncode, 0, res2.stderr)
            content2 = cfg.read_text(encoding="utf-8")
            self.assertEqual(content2.count("ubuntu-dev-workstation-kit:vim9-frosted >>>"), 1)

            # Restore from the first backup restores pre-existing state cleanly
            backups = sorted((home / ".local/share/ubuntu-dev-workstation-kit/backups").glob("20*"))
            self.assertGreaterEqual(len(backups), 2)
            res_restore = self.run_cmd(["bash", "apply.sh", "--restore", str(backups[0])], env_home=home)
            self.assertEqual(res_restore.returncode, 0, res_restore.stderr)
            self.assertEqual(cfg.read_text(encoding="utf-8"), '" user pre-existing line\nset tabstop=4\n')
            self.assertFalse((home / ".vim/coc-settings.json").exists())

    def test_gnome_blur_gtk4_symlink_safety_and_dev_tools(self):
        with tempfile.TemporaryDirectory() as tmp:
            home = Path(tmp)
            theme_css = home / ".themes/Fluent-round-Dark/gtk-4.0/gtk.css"
            theme_css.parent.mkdir(parents=True)
            theme_css.write_text("/* original theme css */\n", encoding="utf-8")
            gtk4_link = home / ".config/gtk-4.0/gtk.css"
            gtk4_link.parent.mkdir(parents=True)
            gtk4_link.symlink_to(theme_css)

            res = self.run_cmd(
                ["bash", "apply.sh", "--only", "gnome-blur,fonts-ime,dev-tools-theme", "--gtk4"],
                env_home=home,
            )
            self.assertEqual(res.returncode, 0, res.stderr)
            # Symlink was replaced without mutating original theme file
            self.assertFalse(gtk4_link.is_symlink())
            self.assertIn(f"file://{home}/.themes/Fluent-round-Dark/gtk-4.0/gtk.css", gtk4_link.read_text(encoding="utf-8"))
            self.assertEqual(theme_css.read_text(encoding="utf-8"), "/* original theme css */\n")
            self.assertTrue((home / ".tmux.conf").is_file())
            self.assertIn(str(home), (home / ".config/qt5ct/qt5ct.conf").read_text(encoding="utf-8"))

            # Roll back restores original symlink and removes newly created files
            res_r = self.run_cmd(["bash", "apply.sh", "--restore"], env_home=home)
            self.assertEqual(res_r.returncode, 0, res_r.stderr)
            self.assertTrue(gtk4_link.is_symlink())
            self.assertEqual(os.readlink(gtk4_link), str(theme_css))
            self.assertFalse((home / ".tmux.conf").exists())

    def test_chrome_theme_script_atomic_update_and_restore(self):
        with tempfile.TemporaryDirectory() as tmp:
            home = Path(tmp)
            prefs = home / ".config/google-chrome/Default/Preferences"
            prefs.parent.mkdir(parents=True)
            original = {"profile": {"name": "Work"}, "extensions": {"theme": {"system_theme": 1}}}
            prefs.write_text(json.dumps(original), encoding="utf-8")

            res = self.run_cmd(
                ["bash", "modules/dev-tools-theme/apply-chrome-theme.sh", "--skip-process-check"],
                env_home=home,
            )
            self.assertEqual(res.returncode, 0, res.stderr)
            updated = json.loads(prefs.read_text(encoding="utf-8"))
            self.assertEqual(updated["profile"]["name"], "Work")
            self.assertEqual(updated["extensions"]["theme"]["system_theme"], 0)
            self.assertEqual(updated["browser"]["theme"]["color_scheme2"], 2)
            self.assertEqual(updated["webkit"]["webprefs"]["fonts"]["fixed"]["Zyyy"], "Sarasa Term SC Nerd")

            res_r = self.run_cmd(
                ["bash", "modules/dev-tools-theme/apply-chrome-theme.sh", "--restore", "--skip-process-check"],
                env_home=home,
            )
            self.assertEqual(res_r.returncode, 0, res_r.stderr)
            restored = json.loads(prefs.read_text(encoding="utf-8"))
            self.assertEqual(restored, original)

    def test_gnome_blur_mem_guard_dry_run_install_and_restore(self):
        with tempfile.TemporaryDirectory() as tmp:
            home = Path(tmp)
            skip_env = {"WORKSTATION_KIT_SKIP_SYSTEMCTL": "1"}

            res_dry = self.run_cmd(
                ["bash", "apply.sh", "--dry-run", "--only", "gnome-blur", "--enable-mem-guard"],
                env_home=home,
                extra_env=skip_env,
            )
            self.assertEqual(res_dry.returncode, 0, res_dry.stderr)
            self.assertIn("gnome-shell-mem-guard.sh", res_dry.stdout)
            self.assertIn("gnome-shell-mem-guard.timer", res_dry.stdout)
            self.assertEqual(list(home.iterdir()), [])

            res_apply = self.run_cmd(
                ["bash", "apply.sh", "--only", "gnome-blur", "--enable-mem-guard", "--gtk3"],
                env_home=home,
                extra_env=skip_env,
            )
            self.assertEqual(res_apply.returncode, 0, res_apply.stderr)
            guard_bin = home / ".local/bin/gnome-shell-mem-guard.sh"
            guard_svc = home / ".config/systemd/user/gnome-shell-mem-guard.service"
            guard_tmr = home / ".config/systemd/user/gnome-shell-mem-guard.timer"
            self.assertTrue(guard_bin.is_file())
            self.assertTrue(os.access(guard_bin, os.X_OK))
            self.assertTrue(guard_svc.is_file())
            self.assertTrue(guard_tmr.is_file())
            self.assertIn("org.gnome.Shell@x11.service", guard_bin.read_text(encoding="utf-8"))

            res_restore = self.run_cmd(
                ["bash", "apply.sh", "--restore"],
                env_home=home,
                extra_env=skip_env,
            )
            self.assertEqual(res_restore.returncode, 0, res_restore.stderr)
            self.assertFalse(guard_bin.exists())
            self.assertFalse(guard_svc.exists())
            self.assertFalse(guard_tmr.exists())

    def test_apply_gnome_blur_low_gpu_flag(self):
        res_default = self.run_cmd(["bash", "modules/gnome-blur/apply-gnome-blur.sh", "--dry-run"])
        self.assertEqual(res_default.returncode, 0, res_default.stderr)
        res_low = self.run_cmd(["bash", "modules/gnome-blur/apply-gnome-blur.sh", "--dry-run", "--low-gpu"])
        self.assertEqual(res_low.returncode, 0, res_low.stderr)
        self.assertIn("applications/blur true", res_low.stdout)
        # On Ubuntu 22.04 runners, verify hacks-level switches from 3 to 1
        if "hacks-level" in res_default.stdout:
            self.assertIn("hacks-level 3", res_default.stdout)
            self.assertIn("hacks-level 1", res_low.stdout)


if __name__ == "__main__":
    unittest.main()
