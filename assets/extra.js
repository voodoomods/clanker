// The site's two small behaviours: the copy button of the install line,
// and the buttons on a benchmark page that show only the rows where
// clanker is ahead, level or behind.
//
// Material loads pages without a full reload (navigation.instant), so
// this runs on every page it shows, through document$.

function ckCopyButtons(root) {
  root.querySelectorAll("[data-ck-copy] button").forEach(function (button) {
    button.addEventListener("click", function () {
      var code = button.parentElement.querySelector("code");
      navigator.clipboard.writeText(code.textContent.trim()).then(function () {
        var was = button.textContent;
        button.textContent = "Copied";
        setTimeout(function () { button.textContent = was; }, 1500);
      });
    });
  });
}

function ckRowFilter(root) {
  var buttons = root.querySelectorAll(".ck-filter__b");
  if (!buttons.length) return;
  buttons.forEach(function (button) {
    button.setAttribute("aria-pressed", button.classList.contains("ck-filter__b--on"));
    button.addEventListener("click", function () {
      var show = button.dataset.show;
      buttons.forEach(function (b) {
        b.classList.toggle("ck-filter__b--on", b === button);
        b.setAttribute("aria-pressed", b === button);
      });
      root.querySelectorAll(".ck-row").forEach(function (row) {
        row.hidden = show !== "all" && row.dataset.verdict !== show;
      });
      // A chart with no row left says so instead of standing empty.
      root.querySelectorAll(".ck-chart").forEach(function (chart) {
        var left = chart.querySelectorAll(".ck-row:not([hidden])").length;
        chart.classList.toggle("ck-chart--empty", left === 0);
      });
    });
  });
}

function ckStart() {
  ckCopyButtons(document);
  ckRowFilter(document);
}

if (typeof document$ !== "undefined") {
  document$.subscribe(ckStart);
} else {
  document.addEventListener("DOMContentLoaded", ckStart);
}
