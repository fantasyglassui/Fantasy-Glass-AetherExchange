/* One place for the download link.
   Until CurseForge approves the project, every download button goes to the GitHub release.
   When it is live, put the project address between the quotes and the buttons switch over. */
const CURSEFORGE_URL = "https://www.curseforge.com/wow/addons/fantasy-glass-aetherexchange";

(function () {
  if (!CURSEFORGE_URL) return;
  document.querySelectorAll('a[data-link="download"]').forEach(function (a) { a.href = CURSEFORGE_URL; });
  document.querySelectorAll('[data-when="listed"]').forEach(function (el) { el.hidden = false; });
  document.querySelectorAll('[data-when="pending"]').forEach(function (el) { el.hidden = true; });
})();
