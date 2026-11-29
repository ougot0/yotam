/* =========================================================
   Ougot — Rendu des produits depuis content.json
   (piloté par Simple Commerce)
   ---------------------------------------------------------
   Le contenu éditable vit dans content.json. Ce script lit
   ce fichier et construit les cartes produits + les tarifs
   plateaux, puis active les interactions (script.js).
   ========================================================= */
(function () {
  "use strict";

  function esc(s) {
    return String(s == null ? "" : s).replace(/[&<>"]/g, function (c) {
      return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;" }[c];
    });
  }

  function cakeCard(p) {
    var tailles = p.tailles || [];
    var first = tailles[0] || {};
    var kinds = p.cacherout && p.cacherout.length ? p.cacherout : ["Parvé", "Halavi"];
    var imgs = (p.images && p.images.length) ? p.images : [p.image];
    var avail = p.disponible !== false;
    var html = '<article class="cake reveal is-visible' + (avail ? "" : " is-unavailable") + '" data-sc-id="' + esc(p.id) + '">';
    html += '<div class="cake-media">' + (avail ? "" : '<span class="cake-badge">Indisponible</span>') + '<img src="' + esc(imgs[0]) + '" alt="' + esc(p.nom) + '" loading="lazy" /></div>';
    html += '<div class="cake-body">';
    if (imgs.length > 1) {
      html += '<div class="cake-thumbs">';
      imgs.forEach(function (u, i) {
        html += '<img class="cake-thumb' + (i === 0 ? " is-active" : "") + '" src="' + esc(u) + '" alt="" loading="lazy" />';
      });
      html += '</div>';
    }
    html += '<div class="cake-head"><h3>' + esc(p.nom) + '</h3><span class="price">' + esc(first.prix) + '&nbsp;€</span></div>';
    html += '<p class="cake-desc">' + esc(p.description) + '</p>';
    html += '<div class="cake-options">';
    html += '<div class="opt-group opt-size" role="group" aria-label="Nombre de personnes">';
    tailles.forEach(function (t, i) {
      html += '<button type="button" class="opt' + (i === 0 ? " is-active" : "") + '"' +
        ' data-price="' + esc(t.prix) + '" data-serves="' + esc(t.serves) + '"' +
        (t.pay ? ' data-pay="' + esc(t.pay) + '"' : "") + '>' +
        esc(t.serves) + ' · ' + esc(t.prix) + ' €</button>';
    });
    html += '</div>';
    html += '<div class="opt-group opt-kind" role="group" aria-label="Parvé ou halavi">';
    kinds.forEach(function (k, i) {
      html += '<button type="button" class="opt' + (i === 0 ? " is-active" : "") + '" data-kind="' + esc(k) + '">' + esc(k) + '</button>';
    });
    html += '</div></div>';
    html += '<div class="cake-actions">' + (avail
      ? '<button type="button" class="btn btn-dark btn-block cake-order">Commander</button>'
      : '<button type="button" class="btn btn-block" disabled aria-disabled="true" style="opacity:.55;cursor:not-allowed;">Indisponible</button>') + '</div>';
    html += '</div></article>';
    return html;
  }

  function cookieCard(c) {
    var formats = c.formats || [];
    var first = formats[0] || {};
    var gouts = c.gouts || [];
    var html = '<article class="cake reveal is-visible cookie-card" data-sc-id="' + esc(c.id) + '">';
    html += '<div class="cake-media"><img src="' + esc(c.image) + '" alt="' + esc(c.nom) + '" loading="lazy" /></div>';
    html += '<div class="cake-body">';
    html += '<div class="cake-head"><h3>' + esc(c.nom) + '</h3><span class="price">' + esc(first.prix) + '&nbsp;€</span></div>';
    html += '<p class="cake-desc">' + esc(c.description) + '</p>';
    html += '<div class="cake-options">';
    html += '<div class="opt-group opt-size" role="group" aria-label="Format">';
    formats.forEach(function (f, i) {
      html += '<button type="button" class="opt' + (i === 0 ? " is-active" : "") + '"' +
        ' data-price="' + esc(f.prix) + '" data-serves="' + esc(f.label) + '">' +
        esc(f.label) + ' · ' + esc(f.prix) + ' €</button>';
    });
    html += '</div>';
    html += '<div class="opt-group opt-flavor" role="group" aria-label="Goût">';
    gouts.forEach(function (g, i) {
      var kosher = (g.cacherout && g.cacherout.length ? g.cacherout : ["Parvé", "Halavi"]).join(",");
      html += '<button type="button" class="opt' + (i === 0 ? " is-active" : "") + '"' +
        ' data-flavor="' + esc(g.nom) + '" data-kosher="' + esc(kosher) + '">' + esc(g.nom) + '</button>';
    });
    html += '</div>';
    html += '<div class="opt-group opt-kind" role="group" aria-label="Parvé ou halavi">';
    html += '<button type="button" class="opt is-active" data-kind="Parvé">Parvé</button>';
    html += '<button type="button" class="opt" data-kind="Halavi">Halavi</button>';
    html += '</div></div>';
    html += '<p class="cookie-kosher-note" hidden style="font-size:.82rem;color:#3b473e;margin:.5rem 0 0;">🧀 Le goût « 3 chocolats » est disponible <strong>uniquement en halavi</strong>.</p>';
    html += '<div class="cake-actions"><button type="button" class="btn btn-dark btn-block cake-order">Commander</button></div>';
    html += '</div></article>';
    return html;
  }

  function beignetCard(b) {
    var imgs = b.images || [];
    var lien = b.lien || "beignets.html";
    var ferme = b.ferme === true;
    var html = '<article class="cake reveal is-visible beignet-card' + (ferme ? " is-unavailable" : "") + '" data-sc-id="beignets">';
    html += '<div class="cake-media">' + (ferme ? '<span class="cake-badge">Commandes fermées</span>' : '') + '<div class="carousel"><div class="carousel-track">';
    imgs.forEach(function (u) { html += '<img src="' + esc(u) + '" alt="' + esc(b.nom) + '" loading="lazy" />'; });
    html += '</div>';
    if (imgs.length > 1) {
      html += '<button type="button" class="carousel-btn carousel-prev" aria-label="Photo précédente">‹</button>';
      html += '<button type="button" class="carousel-btn carousel-next" aria-label="Photo suivante">›</button>';
      html += '<div class="carousel-dots"></div>';
    }
    html += '</div></div>';
    html += '<div class="cake-body">';
    html += '<div class="cake-head"><h3>' + esc(b.nom) + '</h3><span class="price">dès 3&nbsp;€</span></div>';
    html += '<p class="cake-desc">' + esc(b.description) + '</p>';
    html += '<div class="cake-actions">' + (ferme
      ? '<button type="button" class="btn btn-block" disabled aria-disabled="true" style="opacity:.55;cursor:not-allowed;">Commandes fermées</button>'
      : '<a href="' + esc(lien) + '" class="btn btn-dark btn-block cake-beignet-link">Composer ma boîte 🍩</a>') + '</div>';
    html += '</div></article>';
    return html;
  }

  function initCarousels(root) {
    (root || document).querySelectorAll(".carousel").forEach(function (car) {
      if (car.dataset.scBound) return;
      car.dataset.scBound = "1";
      var track = car.querySelector(".carousel-track");
      if (!track) return;
      var slides = track.children.length;
      var dotsC = car.querySelector(".carousel-dots");
      var i = 0;
      function upd() {
        track.style.transform = "translateX(-" + (i * 100) + "%)";
        if (dotsC) dotsC.querySelectorAll(".carousel-dot").forEach(function (x, n) { x.classList.toggle("is-active", n === i); });
      }
      if (dotsC) {
        for (var d = 0; d < slides; d++) {
          (function (d) {
            var b = document.createElement("button");
            b.type = "button"; b.className = "carousel-dot" + (d === 0 ? " is-active" : "");
            b.setAttribute("aria-label", "Photo " + (d + 1));
            b.addEventListener("click", function () { i = d; upd(); });
            dotsC.appendChild(b);
          })(d);
        }
      }
      var prev = car.querySelector(".carousel-prev"), next = car.querySelector(".carousel-next");
      if (prev) prev.addEventListener("click", function () { i = (i - 1 + slides) % slides; upd(); });
      if (next) next.addEventListener("click", function () { i = (i + 1) % slides; upd(); });
      var x0 = null;
      track.addEventListener("touchstart", function (e) { x0 = e.touches[0].clientX; }, { passive: true });
      track.addEventListener("touchend", function (e) {
        if (x0 === null) return;
        var dx = e.changedTouches[0].clientX - x0;
        if (Math.abs(dx) > 40) { i = dx < 0 ? (i + 1) % slides : (i - 1 + slides) % slides; upd(); }
        x0 = null;
      });
    });
  }

  function render(data) {
    if (!data) return;

    // --- Gâteaux + Cookies ---
    var grid = document.getElementById("sc-gateaux");
    if (grid) {
      var out = "";
      if (data.beignets && !data.beignets.masque) out += beignetCard(data.beignets);
      (data.gateaux || []).forEach(function (p) {
        if (!p || p.masque) return;
        out += cakeCard(p);
      });
      if (data.cookies && !data.cookies.masque) out += cookieCard(data.cookies);
      grid.innerHTML = out;
      initCarousels(grid);
    }

    // --- Plateaux ---
    if (data.plateaux) {
      var pl = data.plateaux;
      var showcase = document.getElementById("sc-plateau-img");
      var plImgs = (pl.images && pl.images.length) ? pl.images : (pl.image ? [pl.image] : []);
      if (showcase && plImgs.length) {
        showcase.src = plImgs[0];
        if (plImgs.length > 1) {
          var host = showcase.parentNode;
          var oldtw = host.querySelector(".plateau-thumbs");
          if (oldtw) oldtw.remove();
          var tw = document.createElement("div");
          tw.className = "cake-thumbs plateau-thumbs";
          plImgs.forEach(function (u, i) {
            var t = document.createElement("img");
            t.className = "cake-thumb" + (i === 0 ? " is-active" : "");
            t.src = u; t.alt = ""; t.loading = "lazy";
            t.addEventListener("click", function () {
              showcase.src = u;
              tw.querySelectorAll(".cake-thumb").forEach(function (o) { o.classList.remove("is-active"); });
              t.classList.add("is-active");
            });
            tw.appendChild(t);
          });
          host.appendChild(tw);
        }
      }
      var intro = document.getElementById("sc-plateau-intro");
      if (intro && pl.intro) intro.textContent = pl.intro;
      var card = document.getElementById("sc-plateau-tarifs");
      if (card) {
        card.innerHTML = (pl.tarifs || []).map(function (t) {
          return '<div class="pricing-row"><span>' + esc(t.personnes) +
            '<em>' + esc(t.pieces) + '</em></span><strong>' + esc(t.prix) + '&nbsp;€</strong></div>';
        }).join("");
      }
    }

    // --- Active les interactions (définies dans script.js) ---
    if (typeof window.SC_initProducts === "function") window.SC_initProducts();
    if (typeof window.SC_initCookies === "function") window.SC_initCookies();

    // --- Si le site est fermé, désactive les boutons nouvellement créés ---
    if (window.SC_CLOSED && typeof window.SC_disableOrderControls === "function") {
      window.SC_disableOrderControls(document);
    }
  }

  function boot() {
    if (window.SC_CONTENT) { render(window.SC_CONTENT); return; }
    if (window.fetch) {
      fetch("content.json", { cache: "no-store" })
        .then(function (r) { return r.ok ? r.json() : null; })
        .then(render)
        .catch(function () { /* en cas d'échec, les conteneurs restent vides */ });
    }
  }

  if (document.readyState === "loading") document.addEventListener("DOMContentLoaded", boot);
  else boot();
})();
