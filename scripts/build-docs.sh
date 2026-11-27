#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

# Le manuel exporté inclut le parcours débutant, les chapitres illustrés et les références.
SOURCE_FILES=(
  docs/gnome-51/index.md
  docs/gnome-51/90-traduction-integrale-plateforme-gnome.md
  docs/gnome-51/91-glib-boucle-principale-evenements.md
  docs/gnome-51/92-glib-contextes-principaux-threads-taches.md
  docs/gnome-51/93-gio-presentation-generale.md
  docs/gnome-51/94-gobject-systeme-types-partie-1.md
  docs/gnome-51/95-gobject-systeme-types-partie-2.md
  docs/gnome-51/96-gobject-classe-base-construction-gestion-memoire.md
  docs/gnome-51/97-gobject-proprietes-param-spec-notifications.md
  docs/gnome-51/98-gobject-closures-systeme-signaux.md
  docs/gnome-51/99-gobject-api-avancee-signaux-diagnostic.md
  docs/gnome-51/100-gmodule-chargement-dynamique-gtypemodule.md
  docs/gnome-51/101-glib-structures-donnees-collections.md
  docs/gnome-51/roadmap-traduction-integrale.md
  docs/gnome-51/inventaires/glib-gobject-gio-gmodule.md
  docs/gnome-51/102-gi-docgen-inventaire-api.md
  docs/gnome-51/103-glib-compilation-applications.md
  docs/gnome-51/104-glib-ecriture-applications.md
  docs/gnome-51/105-glib-compilation-croisee.md
  docs/gnome-51/106-glib-execution-applications.md
  docs/gnome-51/107-glib-compilation-bibliotheque.md
  docs/gnome-51/108-glib-support-bug-reports.md
  docs/gnome-51/109-glib-gvariant-format-strings.md
  docs/gnome-51/110-glib-gvariant-text-format.md
  docs/gnome-51/111-glib-conversions-ensembles-caracteres.md
  docs/gnome-51/112-glib-internationalisation.md
  docs/gnome-51/00-bien-demarrer.md
  docs/gnome-51/01-architecture.md
  docs/gnome-51/01-creer-premier-theme.md
  docs/gnome-51/02-css-debutant.md
  docs/gnome-51/12-inspection-et-diagnostic-css.md
  docs/gnome-51/09-construction-validation.md
  docs/gnome-51/03-atelier-gnome-shell.md
  docs/gnome-51/13-panneau-superieur-shell.md
  docs/gnome-51/14-vue-activites-overview.md
  docs/gnome-51/15-menus-reglages-notifications.md
  docs/gnome-51/16-ecran-verrouillage-gdm.md
  docs/gnome-51/17-osd-dialogues-alt-tab-capture.md
  docs/gnome-51/18-clavier-ibus-accessibilite.md
  docs/gnome-51/23-composants-shell-specialises.md
  docs/gnome-51/02-gnome-shell.md
  docs/gnome-51/43-inventaire-selecteurs-shell-51.md
  docs/gnome-51/08-catalogue-pratique-composants.md
  docs/gnome-51/04-atelier-gtk.md
  docs/gnome-51/05-libadwaita.md
  docs/gnome-51/11-applications-gnome.md
  docs/gnome-51/19-gtk3-theming-detaille.md
  docs/gnome-51/20-gtk4-theming-detaille.md
  docs/gnome-51/21-libadwaita-theming-detaille.md
  docs/gnome-51/30-css-applications-gresource.md
  docs/gnome-51/38-applications-qt-electron.md
  docs/gnome-51/03-gtk-libadwaita.md
  docs/gnome-51/42-gtk-css-variables-requetes-media.md
  docs/gnome-51/55-gtk423-libadwaita110-nouveautes-thematisation.md
  docs/gnome-51/56-gtk423-arbres-css-selecteurs-etats-widgets.md
  docs/gnome-51/57-gtk423-inventaire-widgets-arbres-css.md
  docs/gnome-51/58-gtk-inspector-diagnostic-css-tests-visuels.md
  docs/gnome-51/59-automatisation-tests-themes-gtk.md
  docs/gnome-51/60-tests-automatises-theme-gnome-shell-st.md
  docs/gnome-51/61-tests-compatibilite-extensions-shell-51.md
  docs/gnome-51/62-tests-non-regression-cycle-vie-extensions.md
  docs/gnome-51/63-tests-performance-stabilite-extensions.md
  docs/gnome-51/64-tests-accessibilite-extensions-shell.md
  docs/gnome-51/65-securite-robustesse-extensions-shell.md
  docs/gnome-51/66-audit-publication-extensions-shell.md
  docs/gnome-51/67-maintenance-migrations-versions-extensions.md
  docs/gnome-51/68-diagnostic-debugging-performances-extensions.md
  docs/gnome-51/69-accessibilite-traductions-internationalisation.md
  docs/gnome-51/70-api-changements-portage-extensions-shell-51.md
  docs/gnome-51/71-indicateurs-menus-reglages-rapides-extensions.md
  docs/gnome-51/72-dbus-services-communication-interprocessus-extensions.md
  docs/gnome-51/73-fournisseurs-recherche-vue-activites-extensions.md
  docs/gnome-51/74-conception-preferences-gtk4-libadwaita.md
  docs/gnome-51/75-raccourcis-clavier-keybindings-extensions.md
  docs/gnome-51/76-gestes-controleurs-evenements-interactions-tactiles.md
  docs/gnome-51/77-gestion-fenetres-espaces-travail-extensions.md
  docs/gnome-51/78-moniteurs-geometrie-changements-affichage-extensions.md
  docs/gnome-51/79-notifications-message-tray-centre-notifications-extensions.md
  docs/gnome-51/80-modes-session-ecran-verrouille-extensions.md
  docs/gnome-51/81-catalogue-applications-activation-suivi-fenetres.md
  docs/gnome-51/82-actions-desktop-dbus-menus-contextuels-lanceurs.md
  docs/gnome-51/83-dash-favoris-lanceurs-vue-activites.md
  docs/gnome-51/84-dossiers-applications-categories-grille.md
  docs/gnome-51/85-fichiers-desktop-visibilite-decouverte-applications.md
  docs/gnome-51/86-themes-icones-resolution-rendu-shell.md
  docs/gnome-51/87-icones-symboliques-couleurs-contraste-etats.md
  docs/gnome-51/88-icones-applications-emblemes-badges.md
  docs/gnome-51/89-animations-transitions-effets-icones.md
  docs/gnome-51/06-icones-curseurs-polices-fonds.md
  docs/gnome-51/22-ressources-icones-curseurs-polices-fonds-sons.md
  docs/gnome-51/32-themes-icones-freedesktop-detail.md
  docs/gnome-51/33-themes-curseurs-xcursor-detail.md
  docs/gnome-51/34-fontconfig-typographie-detail.md
  docs/gnome-51/31-couleurs-profils-ecrans-rendu.md
  docs/gnome-51/06-ressources-visuelles.md
  docs/gnome-51/05-parametres-gnome.md
  docs/gnome-51/07-parametres-installation-diagnostic.md
  docs/gnome-51/07-extensions-mutter-gdm.md
  docs/gnome-51/24-mutter-fenetres-decorations-ecrans.md
  docs/gnome-51/44-mutter-reglages-fenetres-diagnostic.md
  docs/gnome-51/45-decorations-csd-ssd-wayland-x11.md
  docs/gnome-51/29-developper-extension-shell.md
  docs/gnome-51/39-thematisation-extensions-shell.md
  docs/gnome-51/37-flatpak-themes-sandbox.md
  docs/gnome-51/08-accessibilite.md
  docs/gnome-51/26-comprendre-moteurs-css-gnome.md
  docs/gnome-51/27-construire-theme-shell-scss.md
  docs/gnome-51/46-moteur-css-st-cascade-diagnostic.md
  docs/gnome-51/47-reference-proprietes-css-st-51.md
  docs/gnome-51/48-reference-css-gtk-423-comparaison-st.md
  docs/gnome-51/49-reference-css-gtk3-324.md
  docs/gnome-51/50-reference-libadwaita-110.md
  docs/gnome-51/51-effets-visuels-avances.md
  docs/gnome-51/52-architecture-rendu-shaders-gsk-clutter.md
  docs/gnome-51/53-atelier-pratique-shaders-clutter.md
  docs/gnome-51/54-atelier-effets-verre-depoli-distortion-crt.md
  docs/gnome-51/25-creer-installer-publier-theme.md
  docs/gnome-51/28-tests-visuels-regression-maintenance.md
  docs/gnome-51/04-reference-css.md
  docs/gnome-51/10-sources-et-inventaire.md
  docs/gnome-51/40-glossaire-technique.md
  docs/gnome-51/41-versions-compatibilite.md
)

for source in "${SOURCE_FILES[@]}"; do
  if [[ ! -f "$source" ]]; then
    echo "Fichier documentaire absent : $source" >&2
    exit 1
  fi
done

pandoc "${SOURCE_FILES[@]}" --resource-path=docs/gnome-51 --from=gfm --to=epub3 \
  --metadata title="Manuel complet de personnalisation GNOME 51" \
  --metadata lang=fr --metadata author="G-OS Theme Maker" \
  --toc --toc-depth=3 --output=docs/guide-theme-gnome.epub
HTML_OUTPUT="docs/gnome-51/.guide-theme-gnome.html"
pandoc "${SOURCE_FILES[@]}" --resource-path=docs/gnome-51 --from=gfm --to=html5 --standalone \
  --metadata title="Manuel complet de personnalisation GNOME 51" \
  --metadata lang=fr --css=../guide.css --toc --toc-depth=3 \
  --output="$HTML_OUTPUT"
weasyprint "$HTML_OUTPUT" docs/guide-theme-gnome.pdf
rm -f "$HTML_OUTPUT"
echo "Documentation générée : ${#SOURCE_FILES[@]} sources incluses."
