# NADIR · STATION

Ouvre tes fenêtres à l'heure la plus froide de la nuit. Un écran, un geste :
géolocalisation, météo de la nuit, minimum thermique, puis une vraie alarme.

Implémentation de la maquette **NADIR.dc.html** (projet Claude Design
« App alarme météo minimaliste ») en deux déclinaisons :

| Dossier | Cible | Alarme |
| --- | --- | --- |
| `ios/` | **App native SwiftUI (iOS 26)** — la version de référence | AlarmKit : vraie alarme système, app fermée |
| racine (`index.html`) | Prototype web fidèle (canvas de handoff + app mobile) | Web : sonne si la page est ouverte |

---

## App iOS (`ios/`)

### Lancer

```bash
open ios/NadirStation.xcodeproj
```

- Sélectionner un simulateur iPhone (iOS 26) ou un appareil, puis **Run**.
  **Renseigner ton équipe dans *Signing & Capabilities* (les deux cibles)** :
  la météo passe par WeatherKit, qui exige un provisioning valide — même en
  simulateur, sans équipe la prévision échoue (« Météo indisponible »).
- Simulateur : définir une position via *Features → Location → Custom Location*
  (ex. Lyon `45.76, 4.83`), sinon la géolocalisation échoue.
- Au premier réglage, iOS demande la **position** puis l'autorisation
  **alarmes et minuteurs** (AlarmKit).

Le projet `.xcodeproj` est généré par [XcodeGen](https://github.com/yonaskolb/XcodeGen)
depuis `ios/project.yml` — après ajout/suppression de fichiers : `cd ios && xcodegen`.

### Flux réel

1. `LocationService` — un fix « pendant l'utilisation » (`CLServiceSession` + `CLLocationUpdate`).
2. `ForecastService` — **Apple WeatherKit** (inclus dans l'abonnement développeur,
   500 k appels/mois), température heure par heure de ce matin à après-demain.
   L'attribution « Apple Weather » requise est dans le pied de page À PROPOS.
3. `NightPlanner` — fenêtre 22 h → 08 h (ou nuit en cours avant 07 h 30), minimum
   thermique raffiné à la minute (sommet de parabole sur les points horaires),
   projection de la courbe dans la géométrie exacte du design (345 × 158).
4. `AlarmService` — AlarmKit. La séquence s'arrête à « PRÊT À ACTIVER » : seul
   le levier (vert = posée, rouge = aucune) programme l'alarme. Chaque activation
   pose une **cascade** — l'alarme principale plus deux rappels à +3 et +6 min,
   car la sonnerie système ne boucle qu'environ une minute. Le bouton « Arrêter »
   (`StopAlarmIntent`) coupe la sonnerie, annule le reste de la cascade et efface
   le plan. La confirmation d'activation rappelle les deux pièges réels (volume
   « Sonnerie et alertes », casque connecté) et propose une **sonnerie d'essai à
   15 s** pour vérifier en conditions réelles.
   **Permission refusée** : pas d'écran d'erreur — l'heure et la courbe restent
   consultables (« SANS ALARME · ○ OFF »), la note invite à régler son propre
   réveil sur l'heure affichée, et glisser sur ON retente la programmation
   (iOS n'autorise qu'une seule popup : si toujours refusée, le levier ouvre
   directement les Réglages de NADIR).
5. `PlanStore` — le plan persiste une nuit : relancer l'app → « DÉJÀ RÉGLÉE ».

Au premier lancement, un **onboarding** en trois temps (le creux de la nuit,
la position, l'alarme) explique le concept et demande chaque permission après
l'avoir justifiée — refuser ne bloque rien, « PLUS TARD » passe.

L'écran repos donne accès à **À PROPOS** (bouton « ? ») : l'étymologie du nom
(nadir, l'opposé du zénith → le nadir thermique), le refroidissement radiatif
nocturne, le rafraîchissement passif, la mesure (fenêtre 22 h → 08 h, minimum
affiné à la minute), le principe une-seule-nuit, et le crédit — conçue et
développée par Solal Gendrin, conseiller métropolitain écologiste (Métropole
de Lyon).

### Widget (`ios/NadirWidget/`)

Le point le plus froid sur l'écran d'accueil, petit et moyen : l'heure en dégradé
« heat », la courbe de la nuit avec son repère, un tap ouvre la station. En veille
(« --:-- », nuit plate) quand aucune alarme n'est posée ; la timeline expire
d'elle-même au passage du minimum. Le plan est partagé via l'App Group
`group.com.solalgendrin.nadir` — sur appareil, la capability App Groups doit être
activée pour les deux cibles avec ton équipe. Vérification visuelle sans
simulateur : lancer l'app avec `-renderWidget` écrit les rendus dans Documents.

### Démo (Debug uniquement)

Comme les puces du prototype : appui long sur « STATION · V1.0 » (écran repos)
→ SÉQUENCE / RÉGLÉE / DÉJÀ RÉGLÉE / ERREUR avec les données de la maquette.
Ou au lancement : `-demoState idle|sequence|done|already|error|arm`.

### Design

Valeurs de `NADIR.dc.html` reprises à l'identique : couleurs (`Theme.swift`),
Space Grotesk / Space Mono embarquées (`Resources/Fonts/`, licences OFL/Apache),
dégradé « heat » + grain du 04:17 (`HeatTimeView`), courbe tracée une fois
(`NightCurveView`), levier ON/OFF (0,5 s, courbe du prototype), chorégraphie
650 / 750 / 850 / 800 / 400 ms du journal terminal.

---

## Prototype web (racine)

```bash
python3 -m http.server 8000   # http://localhost:8000
```

Desktop : le canvas de handoff (légende + boutons de démo + téléphone).
Mobile (< 980 px) : l'app plein écran. Mêmes APIs (géoloc navigateur,
Open-Meteo, géocodage inversé BigDataCloud), alarme persistée en
`localStorage` — elle ne sonne que si la page est ouverte ; la version
iOS est là pour la vraie alarme.

---

## Logo

`assets/nadir-logo.png` (et l'icône iOS) est **regénéré** à partir du dégradé
« heat » du design : l'original du projet Claude Design (~8 Mo) dépasse le
plafond de lecture de l'API (256 Ko). Pour retrouver l'original : remplacer
`assets/nadir-logo.png` (web) et
`ios/NadirStation/Resources/Assets.xcassets/{AppIcon.appiconset,NadirLogo.imageset}/…` (iOS).
