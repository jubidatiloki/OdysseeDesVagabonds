/// Journal des versions (écran « Nouveautés »), la plus récente d'abord :
/// une ligne courte par modification. À compléter à chaque changement de
/// version (voir `version.dart` et CLAUDE.md).
library;

/// Nature d'une modification.
enum TypeChangement {
  ajout('Ajout'),
  amelioration('Amélioration'),
  correction('Correction');

  const TypeChangement(this.libelle);
  final String libelle;
}

/// Une modification : sa nature et son résumé.
typedef Changement = ({TypeChangement type, String texte});

/// Une version : numéro, date (jj/mm/aaaa), modifications.
typedef VersionChangelog = ({
  String version,
  String date,
  List<Changement> changements,
});

const _a = TypeChangement.ajout;
const _m = TypeChangement.amelioration;
const _c = TypeChangement.correction;

const List<VersionChangelog> kChangelog = [
  (
    version: '0.93.2',
    date: '06/12/2026',
    changements: [
      (
        type: _m,
        texte:
            'Cartes : un pion se déplace par son cercle seulement, plus par son nom.',
      ),
    ],
  ),
  (
    version: '0.93.1',
    date: '06/12/2026',
    changements: [
      (
        type: _m,
        texte:
            'Cartes : brouillard de guerre enregistré 3 s après la dernière modification du MJ.',
      ),
    ],
  ),
  (
    version: '0.93.0',
    date: '06/12/2026',
    changements: [
      (
        type: _m,
        texte:
            'Cartes : pions des PJ cerclés de vert autour de la race et de la classe, sans grand anneau.',
      ),
      (
        type: _a,
        texte: "Cartes : chaque PJ voit son propre personnage cerclé d'orange.",
      ),
    ],
  ),
  (
    version: '0.92.2',
    date: '06/12/2026',
    changements: [
      (
        type: _c,
        texte:
            'Notes personnelles : mises à jour en direct en séance (modifiées ailleurs ou sur un autre appareil).',
      ),
      (
        type: _c,
        texte:
            'Notes personnelles : enregistrées automatiquement, rien ne se tape avant leur chargement.',
      ),
    ],
  ),
  (
    version: '0.92.1',
    date: '05/12/2026',
    changements: [
      (
        type: _m,
        texte:
            'Cartes : le MJ replie les réglages vers la droite, le bouton « Réglages » les réaffiche.',
      ),
    ],
  ),
  (
    version: '0.92.0',
    date: '05/12/2026',
    changements: [
      (
        type: _m,
        texte:
            'Campagne : permissions lisibles pour les PJ (sections, coches vertes, valeurs en pastille).',
      ),
      (
        type: _m,
        texte:
            'Cartes : pions à placer repliés, le bouton « Pions » est à gauche de la carte.',
      ),
    ],
  ),
  (
    version: '0.91.1',
    date: '05/12/2026',
    changements: [
      (
        type: _c,
        texte:
            'Notes personnelles : une seule note pour toute la campagne (les anciennes, par séance, y sont reprises).',
      ),
    ],
  ),
  (
    version: '0.91.0',
    date: '05/12/2026',
    changements: [
      (
        type: _a,
        texte:
            'Campagne : le PJ lit et écrit ses notes personnelles hors séance, séance par séance.',
      ),
      (
        type: _a,
        texte:
            'Cartes : pions à placer à gauche de la carte, à toucher ou à glisser sur la carte.',
      ),
      (
        type: _a,
        texte:
            'Paramètres : réglages et pions des cartes visibles ou cachés par défaut.',
      ),
      (
        type: _m,
        texte:
            'Séance : « Mes notes de séance » devient « Notes personnelles ».',
      ),
    ],
  ),
  (
    version: '0.90.0',
    date: '04/12/2026',
    changements: [
      (
        type: _a,
        texte:
            'Séance : le MJ peut montrer une carte à certains PJ seulement (« Visible uniquement par … »).',
      ),
      (
        type: _m,
        texte:
            'Séance : les notes du PJ sont en bas du menu de gauche ; sa fiche ou la carte reste au centre.',
      ),
      (
        type: _m,
        texte:
            'Cartes : les réglages du MJ restent affichés à droite de la carte (par-dessus sur petit écran).',
      ),
    ],
  ),
  (
    version: '0.89.0',
    date: '04/12/2026',
    changements: [
      (
        type: _a,
        texte:
            'Cartes : appui long ou clic droit pour montrer un endroit à tous (5 secondes).',
      ),
      (
        type: _a,
        texte:
            'Cartes : brouillard de guerre peint case par case par le MJ, opaque pour les PJ.',
      ),
      (
        type: _a,
        texte:
            'Cartes : marqueurs du MJ (fumée, feu, glace, piège…), à déplacer et agrandir.',
      ),
      (
        type: _a,
        texte:
            'Cartes : créatures préparées à l\'avance, cachées en séance dans le groupe « Préparées ».',
      ),
      (
        type: _a,
        texte:
            'Campagnes : export dans un fichier et import comme nouvelle campagne.',
      ),
      (
        type: _m,
        texte:
            'Cartes : tous les réglages du MJ dans un panneau à côté de la carte.',
      ),
      (
        type: _a,
        texte:
            "Séance : le MJ change la visibilité d'un jet dans les logs (toucher l'œil).",
      ),
      (
        type: _a,
        texte:
            'Création : fiche complète des races et classes au survol, bouton « Détails ».',
      ),
      (
        type: _m,
        texte:
            'Campagne : changer de personnage suit les règles pour rejoindre ; création possible.',
      ),
      (
        type: _m,
        texte:
            'Séance : les notes du PJ sont en bas de la colonne de gauche, toujours visibles.',
      ),
      (
        type: _m,
        texte: 'Séance : les favoris restent aussi dans leur catégorie.',
      ),
      (
        type: _c,
        texte:
            'Séance : les messages lus ne se signalent plus de nouveau au retour dans la séance.',
      ),
    ],
  ),
  (
    version: '0.88.0',
    date: '03/12/2026',
    changements: [
      (
        type: _a,
        texte: 'Notes de séances : le MJ autorise des PJ à les modifier '
            '(Paramètres de la séance).',
      ),
      (
        type: _m,
        texte: 'Réaction : aussi hors combat (sans limite), notée « au tour '
            'de … » en combat.',
      ),
      (
        type: _m,
        texte: 'Notes de séances : bouton Recharger ; les lignes ajoutées '
            'entre-temps sont gardées.',
      ),
      (
        type: _c,
        texte: "Séance : l'ordre d'une embuscade n'est plus perdu quand le MJ "
            'quitte puis revient.',
      ),
      (
        type: _c,
        texte: 'Notes de séances : deux lignes automatiques arrivées ensemble '
            "ne s'écrasent plus.",
      ),
    ],
  ),
  (
    version: '0.87.0',
    date: '01/12/2026',
    changements: [
      (
        type: _a,
        texte: 'Compétences : condition des réactions, affichée sur la fiche, '
            'dans la fenêtre et en mode Réaction.',
      ),
      (
        type: _m,
        texte: 'Séance : le MJ donne un bonus ou un malus à toute créature '
            '(et la CA des créatures en tient compte).',
      ),
      (
        type: _m,
        texte: 'Séance : sauvegarde automatique pendant la séance, même en '
            'manuel (le joueur est prévenu).',
      ),
      (
        type: _m,
        texte: 'Embuscade : les créatures embusquées sont révélées aux PJ, '
            'carte et vrai nom.',
      ),
      (
        type: _c,
        texte: 'Séance : fenêtre de réaction aussi avec un MJ sur une version '
            'plus ancienne, ou une attaque sur plusieurs cibles.',
      ),
      (
        type: _c,
        texte: 'Séance : fiches entre PJ mieux suivies quand la permission '
            'change (nouveaux essais, copie retirée).',
      ),
    ],
  ),
  (
    version: '0.86.0',
    date: '27/11/2026',
    changements: [
      (
        type: _a,
        texte: 'Séance : fenêtre « Riposte possible ! » quand une attaque '
            'ratée au contact déclenche une réaction.',
      ),
      (
        type: _a,
        texte: 'Séance : groupes repliables à gauche (tous pour le MJ, les '
            'cartes pour tout le monde) ; groupe Butins.',
      ),
      (
        type: _c,
        texte: "Séance : l'équipement changé par un PJ part tout de suite en "
            'ligne, pour que le MJ le voie.',
      ),
    ],
  ),
  (
    version: '0.85.0',
    date: '26/11/2026',
    changements: [
      (
        type: _m,
        texte: 'Séance : liste « Qui agit » du MJ par camp, avec les icônes, '
            'qui joue, les cachés et les morts.',
      ),
      (
        type: _a,
        texte: 'Séance : le MJ fait des tests de statistique avec une '
            'créature (FOR, DEX…).',
      ),
    ],
  ),
  (
    version: '0.84.0',
    date: '26/11/2026',
    changements: [
      (
        type: _a,
        texte: 'Cartes : le MJ décale la grille horizontalement et '
            'verticalement pour la caler sur l\'image.',
      ),
      (
        type: _a,
        texte: 'Compétences : nouvelle catégorie Réaction (Contre-attaque, '
            'Riposte, Tenir en joue, Bouclier mineur…).',
      ),
      (
        type: _m,
        texte: 'Séance : en réaction, seules les compétences de réaction '
            'sont possibles ; l\'esquive compte comme la réaction.',
      ),
      (
        type: _a,
        texte: 'Notes de séance : les réussites et échecs critiques y sont '
            'notés, pour la narration.',
      ),
      (
        type: _m,
        texte: 'Embuscade : notée au début du combat, et les créatures '
            'embusquées cachées sont révélées aux PJ.',
      ),
      (
        type: _c,
        texte: 'Logs : une créature cachée apparaît en « Créature '
            'inconnue » (et non « MJ »), dégâts compris.',
      ),
    ],
  ),
  (
    version: '0.83.0',
    date: '22/11/2026',
    changements: [
      (
        type: _a,
        texte:
            'Cartes : épaisseur des traits de la grille ; 2 cases au moins sur '
            'la largeur.',
      ),
      (
        type: _m,
        texte: 'Cartes : grille réglable même cachée aux PJ (le MJ la voit '
            'pendant le réglage).',
      ),
      (
        type: _a,
        texte: 'Séance : crayon sur les cartes, créatures et butins du MJ pour '
            'régler vite leur visibilité.',
      ),
    ],
  ),
  (
    version: '0.82.0',
    date: '22/11/2026',
    changements: [
      (
        type: _a,
        texte:
            "Cartes : grille d'échelle réglée par le MJ (curseur du nombre de "
            'cases), en séance ou en dehors.',
      ),
      (
        type: _a,
        texte:
            'Séance : le MJ voit toutes ses cartes à gauche ; appui long pour '
            'les montrer ou cacher aux PJ.',
      ),
    ],
  ),
  (
    version: '0.81.1',
    date: '21/11/2026',
    changements: [
      (
        type: _m,
        texte:
            'Cartes : contour des pions selon le camp (vert PJ et alliés, gris '
            'neutres, rouge ennemis).',
      ),
    ],
  ),
  (
    version: '0.81.0',
    date: '21/11/2026',
    changements: [
      (
        type: _a,
        texte:
            'Séance : bouton Embuscade, les embusqués jouent en premier à la '
            'manche 1, puis ordre normal.',
      ),
      (
        type: _a,
        texte:
            'MJ : clic droit (appui long) sur une créature : visibilité, camp, '
            'retrait de la partie.',
      ),
      (
        type: _m,
        texte: 'Cartes : pion lié à sa créature (cachée, retirée, camp, nom) ; '
            'pions retirés avec elle.',
      ),
    ],
  ),
  (
    version: '0.80.0',
    date: '21/11/2026',
    changements: [
      (
        type: _a,
        texte: 'Séance : créatures neutres (un marchand…), ni alliées ni '
            'ennemies, à part dans la liste et les cibles.',
      ),
      (
        type: _a,
        texte: 'Cartes : effets actifs à côté des pions, croix rouge sur une '
            'créature morte.',
      ),
      (
        type: _a,
        texte: 'Butin : le MJ change la quantité de chaque objet (+1, −1).',
      ),
      (
        type: _a,
        texte: 'Dés du MJ : « Qui agit » choisit la créature qui lance, même '
            'avec une carte affichée.',
      ),
    ],
  ),
  (
    version: '0.79.0',
    date: '21/11/2026',
    changements: [
      (
        type: _a,
        texte: 'Logs : les changements de lieu du MJ y sont notés, pour tous.',
      ),
      (
        type: _a,
        texte:
            'Logs : sections par combat et exploration, numérotées, à replier '
            "ou déplier (tout d'un coup aussi).",
      ),
      (
        type: _a,
        texte: 'Bestiaire : 12 PNJ (noble, forgeron, marchand, alchimiste, '
            'herboriste, armurier…), étiquette Commerçant.',
      ),
    ],
  ),
  (
    version: '0.78.1',
    date: '20/11/2026',
    changements: [
      (
        type: _c,
        texte: 'Cartes : nom des pions en entier (sur plusieurs lignes) et à '
            'jour, numéro compris (« Bandit 2 »).',
      ),
    ],
  ),
  (
    version: '0.78.0',
    date: '20/11/2026',
    changements: [
      (
        type: _a,
        texte:
            'Cartes : pions des personnages et des créatures (icône et nom), '
            'à poser, glisser et retirer.',
      ),
      (
        type: _a,
        texte: 'Campagne : permissions des PJ sur les pions (le leur, ceux des '
            'alliés) ; le MJ gère tous les pions.',
      ),
    ],
  ),
  (
    version: '0.77.0',
    date: '20/11/2026',
    changements: [
      (
        type: _a,
        texte:
            'Campagne : actions par tour en combat (1 par défaut : une attaque, '
            'toucher et dégâts), sans limite au choix.',
      ),
      (
        type: _a,
        texte: 'Campagne : inventaire des joueurs défini par le MJ (vidé à '
            "l'acceptation) ou celui du personnage.",
      ),
      (
        type: _a,
        texte: 'Campagne : le MJ peut refuser les personnages existants '
            '(personnage créé pour la campagne).',
      ),
      (
        type: _m,
        texte: 'Inventaire : en campagne, seul le MJ modifie ou supprime les '
            'objets des joueurs.',
      ),
      (
        type: _m,
        texte: "Logs : l'arme utilisée est notée sur chaque jet d'attaque.",
      ),
      (
        type: _m,
        texte: 'Séance : un crâne sur la carte des créatures mortes ; états '
            'au masculin (blessé, vaincu).',
      ),
    ],
  ),
  (
    version: '0.76.1',
    date: '20/11/2026',
    changements: [
      (
        type: _c,
        texte:
            'Combat : une seule liste dans l\'ordre d\'initiative, personnages et créatures mêlés.',
      ),
      (
        type: _c,
        texte:
            'Cartes : CA des alliés et compagnons ; celle des créatures rencontrées pour le MJ.',
      ),
    ],
  ),
  (
    version: '0.76.0',
    date: '20/11/2026',
    changements: [
      (
        type: _a,
        texte:
            'Séance : chat avec toute la table, et conversations privées entre joueurs.',
      ),
      (
        type: _a,
        texte:
            'Combat : bouton Réaction hors de son tour (une par manche), noté dans les logs.',
      ),
      (
        type: _a,
        texte:
            'Combat : après un 20 naturel au toucher, les dégâts suivants sont au maximum, doublés.',
      ),
      (
        type: _a,
        texte:
            'Combat : le MJ confirme si un personnage ou une créature à terre joue son tour.',
      ),
      (
        type: _a,
        texte:
            "Panneau d'actions : recherche, ordre alphabétique et étoile de favori sur chaque action.",
      ),
      (
        type: _a,
        texte:
            'Cartes : CA des personnages, état de santé si les PV sont cachés, créatures en rouge.',
      ),
      (
        type: _a,
        texte:
            'Inventaire : objets de quête (modifiables par le MJ seul) ; 2 épées = 2 lignes.',
      ),
      (
        type: _m,
        texte:
            "Séance : pendant la séance, les PJ ne se soignent plus et n'ajoutent ni argent ni objet.",
      ),
      (
        type: _m,
        texte:
            'Combat : cartes triées par initiative ; une seule carte de dégâts pour deux armes identiques.',
      ),
      (
        type: _m,
        texte:
            'Butin : objets identiques regroupés (on choisit combien en prendre) ; un PJ ne fait que prendre.',
      ),
      (
        type: _m,
        texte:
            "Carte de campagne affichée : les dés restent à droite ; logs dans l'ordre du serveur, sur plusieurs lignes.",
      ),
      (
        type: _c,
        texte:
            'Permissions : les fiches partagées par les autres joueurs arrivent en quelques secondes.',
      ),
    ],
  ),
  (
    version: '0.75.0',
    date: '19/11/2026',
    changements: [
      (
        type: _a,
        texte:
            'Bestiaire : CA des 20 compagnons, familiers et montures qui n\'en avaient pas.',
      ),
      (
        type: _a,
        texte:
            'Permission : les PJ voient leurs fiches entre eux pendant la séance.',
      ),
    ],
  ),
  (
    version: '0.74.1',
    date: '19/11/2026',
    changements: [
      (
        type: _c,
        texte:
            'Séance : les dégâts d\'une créature du MJ sur une autre créature sont bien retirés.',
      ),
      (
        type: _c,
        texte:
            'Séance : un soin lancé sur soi-même n\'est plus annulé juste après.',
      ),
    ],
  ),
  (
    version: '0.74.0',
    date: '19/11/2026',
    changements: [
      (
        type: _a,
        texte:
            'Séance : fenêtre de cibles (soi-même en doré, alliés en vert, ennemis en rouge).',
      ),
      (
        type: _a,
        texte:
            'Séance : sorts à plusieurs cibles (un seul jet pour toutes) ; les soins rendent des PV.',
      ),
      (
        type: _a,
        texte:
            'Séance : icône de bonus / malus sur les cartes, jauges de PV, PM et PE animées.',
      ),
      (
        type: _a,
        texte:
            'Permissions : effets des alliés, effets des créatures, montée de niveau hors séance.',
      ),
      (
        type: _a,
        texte:
            'Logs de séance : nuits de repos (jets de regain) et disparition des invocations.',
      ),
      (
        type: _m,
        texte:
            'Séance : son personnage en tête de liste ; bonus à la main réservés au MJ.',
      ),
      (
        type: _c,
        texte:
            'Jets : un 1 naturel échoue et un 20 naturel réussit toujours, bonus compris.',
      ),
      (
        type: _c,
        texte:
            'Fiche : une modification du MJ n\'est plus masquée par une sauvegarde en attente.',
      ),
    ],
  ),
  (
    version: '0.73.0',
    date: '19/11/2026',
    changements: [
      (
        type: _a,
        texte: "Renforcements : Tenir en joue jusqu'à 3 cibles, Bénédiction et "
            'Distraction charnelle 2 cibles.',
      ),
    ],
  ),
  (
    version: '0.72.1',
    date: '19/11/2026',
    changements: [
      (
        type: _m,
        texte:
            'Nombre de cibles au plus : Cercle de protection, Soin de groupe, '
            'Glas de soutien, Bourrasque, Flèches multiples…',
      ),
    ],
  ),
  (
    version: '0.72.0',
    date: '19/11/2026',
    changements: [
      (
        type: _m,
        texte: 'Magicien : chaque élémentaire devient deux sorts, l\'un pour '
            'l\'invoquer, l\'autre pour se transformer.',
      ),
      (
        type: _a,
        texte: 'Paroles impies : choix des cibles en séance (INT au plus) et '
            'immobilisation affichée sur leur carte.',
      ),
      (
        type: _a,
        texte: 'Afflictions de séance (immobilisation…) sur personnages et '
            'créatures ; Soutien marin : INT cibles.',
      ),
      (
        type: _c,
        texte: 'PV max : une CON négative ne les diminue plus (création, '
            'Style barbaresque).',
      ),
      (
        type: _m,
        texte: 'Notes de séance : la montée de niveau est notée quand elle a '
            'lieu, et la durée de la séance à sa clôture.',
      ),
    ],
  ),
  (
    version: '0.71.0',
    date: '19/11/2026',
    changements: [
      (
        type: _a,
        texte: 'Séance : bonus de CA (toute la CA, au corps à corps, contre la '
            'distance ou les sorts), comptés quand on attaque le personnage.',
      ),
      (
        type: _a,
        texte:
            'Écorces partagées, Cercle de protection, Sanctuaire, Mur d\'air, '
            'Cri de ralliement, Bouclier mineur donnent leur CA.',
      ),
      (
        type: _a,
        texte: 'Bénédiction : l\'option « Armure » donne +1 à la CA.',
      ),
    ],
  ),
  (
    version: '0.70.0',
    date: '19/11/2026',
    changements: [
      (
        type: _a,
        texte:
            'Séance : Bénédiction, Brume, Bénédiction mineure, Charme fugace '
            'et Souffle de ki donnent leur bonus en les lançant.',
      ),
      (
        type: _a,
        texte: 'Une compétence peut donner plusieurs bonus, avec un choix au '
            'lancement (bénir une arme, CON ou DEX).',
      ),
      (
        type: _a,
        texte: 'Bonus de séance sur les tests seuls (hors attaques) ; durées '
            'calculées (« 1d6 + INT », « INT × 10 »).',
      ),
    ],
  ),
  (
    version: '0.69.0',
    date: '19/11/2026',
    changements: [
      (
        type: _a,
        texte: 'Compétences et sorts actifs : cible et durée renseignées pour '
            'toutes les classes, races et sorts de rang 0.',
      ),
      (
        type: _a,
        texte: 'Durées en minutes et en heures (Charme mineur, Lumière…), '
            'aussi pour les bonus de séance.',
      ),
    ],
  ),
  (
    version: '0.68.1',
    date: '19/11/2026',
    changements: [
      (
        type: _m,
        texte: 'Cible d\'une compétence : « alliés (lanceur compris) » et '
            '« alliés, sans le lanceur » distincts.',
      ),
    ],
  ),
  (
    version: '0.68.0',
    date: '19/11/2026',
    changements: [
      (
        type: _a,
        texte: 'Compétences et sorts : cible (soi, une, plusieurs, alliés) et '
            'durée affichées quand elles existent.',
      ),
      (
        type: _a,
        texte: 'Séance : lancer une compétence qui aide donne son bonus à ses '
            'cibles (musique vivifiante : alliés, fin du combat).',
      ),
      (
        type: _a,
        texte: 'Bonus de séance « en actions » (s\'usent à chaque jet) et « en '
            'jours ».',
      ),
    ],
  ),
  (
    version: '0.67.0',
    date: '18/11/2026',
    changements: [
      (
        type: _a,
        texte: 'Séance : donner un bonus ou un malus à d\'autres personnages '
            '(musique du barde, embuscade, sort…).',
      ),
      (
        type: _a,
        texte: 'Bonus reçus ajoutés tout seuls aux jets (attaque, tests, '
            'initiative, dégâts), non retirables par celui qui les reçoit.',
      ),
      (
        type: _a,
        texte: 'Durée au choix : fin du combat, quelques tours, fin de séance '
            'ou jusqu\'au retrait ; même nom : le plus fort compte.',
      ),
    ],
  ),
  (
    version: '0.66.0',
    date: '18/11/2026',
    changements: [
      (
        type: _a,
        texte: 'Séance, butin : bouton « Objet aléatoire » (puissance, '
            'relancer, modifier), comme pour un PJ.',
      ),
      (
        type: _m,
        texte: 'Donner son avis : la case « Me répondre par e-mail » est '
            'retirée.',
      ),
    ],
  ),
  (
    version: '0.65.0',
    date: '18/11/2026',
    changements: [
      (
        type: _a,
        texte: 'Écran « Donner son avis » (menu) : signaler un bug, proposer '
            'une idée ou autre chose.',
      ),
    ],
  ),
  (
    version: '0.64.3',
    date: '16/11/2026',
    changements: [
      (
        type: _m,
        texte: 'Séance : carte affichée, le panneau de droite n\'a plus '
            'd\'onglet Dés et s\'ouvre sur les logs.',
      ),
    ],
  ),
  (
    version: '0.64.2',
    date: '16/11/2026',
    changements: [
      (
        type: _m,
        texte: 'Cartes : pendant l\'ajout, un encadré montre l\'étape '
            '(réduction, envoi), le poids et une barre d\'attente.',
      ),
    ],
  ),
  (
    version: '0.64.1',
    date: '16/11/2026',
    changements: [
      (
        type: _m,
        texte: 'Séance : les cartes diffusées sont en haut de la liste, dans '
            'leur propre bloc « Cartes ».',
      ),
    ],
  ),
  (
    version: '0.64.0',
    date: '16/11/2026',
    changements: [
      (
        type: _a,
        texte: 'Campagnes : onglet « Cartes » du MJ, pour importer (PNG ou '
            'JPEG), consulter, renommer et supprimer ses cartes.',
      ),
      (
        type: _a,
        texte: 'Séance : le MJ diffuse une carte, elle apparaît dans la liste '
            'des PJ et s\'ouvre en grand (zoom).',
      ),
      (
        type: _m,
        texte: 'Cartes : images réduites à l\'import (1600 px, moins de '
            '700 Ko) et lues une seule fois.',
      ),
    ],
  ),
  (
    version: '0.63.0',
    date: '16/11/2026',
    changements: [
      (
        type: _a,
        texte: 'Personnages : « Sauvegarder toutes les fiches » en un fichier, '
            'restauré par le bouton Importer.',
      ),
      (
        type: _m,
        texte: 'Sauvegarde sur l\'appareil : une case par fiche ; une fiche '
            'abîmée ne bloque plus les autres.',
      ),
      (
        type: _m,
        texte: 'Un enregistrement impossible sur l\'appareil (espace plein) '
            'est maintenant signalé.',
      ),
      (
        type: _m,
        texte: 'Android : clé de signature gardée avec le projet, les mises à '
            'jour s\'installent toujours par-dessus.',
      ),
    ],
  ),
  (
    version: '0.62.0',
    date: '13/11/2026',
    changements: [
      (
        type: _m,
        texte: 'Demi-orque : malus racial de SOC ramené à −1, pour '
            'l\'équilibre avec les autres races.',
      ),
      (
        type: _m,
        texte: 'Nain et haut-elfe : passif racial séparé en deux (vision, '
            'puis Enfant des montagnes ou des forêts).',
      ),
      (
        type: _m,
        texte: 'Fiche de personnage : la carte « Effets reçus » est retirée.',
      ),
    ],
  ),
  (
    version: '0.61.1',
    date: '13/11/2026',
    changements: [
      (
        type: _c,
        texte: 'Séance : nouveaux PV, PM et PE visibles de tous après une '
            'montée de niveau.',
      ),
      (
        type: _c,
        texte: 'Séance : PV à jour sur la carte chez le MJ et les autres PJ '
            'après une esquive ou des dégâts.',
      ),
      (
        type: _m,
        texte: 'Séance : en exploration, les sorts sont repliés comme les '
            'attaques et les compétences.',
      ),
    ],
  ),
  (
    version: '0.61.0',
    date: '12/11/2026',
    changements: [
      (
        type: _a,
        texte: 'Séance : créature alliée des PJ (escorte…), avec les '
            'personnages et jouée par le MJ.',
      ),
      (
        type: _c,
        texte: 'Séance : la montée de niveau accordée ne passe plus au '
            'nouveau personnage d\'un joueur.',
      ),
    ],
  ),
  (
    version: '0.60.0',
    date: '12/11/2026',
    changements: [
      (
        type: _a,
        texte: 'Séance : une fenêtre demande d\'esquiver ou de subir, puis '
            'le dé roule et le résultat détaille les PV perdus.',
      ),
      (
        type: _m,
        texte: 'Séance, combat : attaques, sorts et compétences du joueur '
            'attendent son tour.',
      ),
      (
        type: _m,
        texte: 'Notes de séance : heures de début et de fin du combat, '
            'adversaires regroupés, sans les familiers.',
      ),
      (
        type: _m,
        texte: 'Notes de séance : changement de lieu avec l\'ancien et le '
            'nouveau (Forêt → Blancherive).',
      ),
      (
        type: _c,
        texte: 'Séance : un personnage renommé pendant la séance change de '
            'nom sur sa carte, pour tous.',
      ),
    ],
  ),
  (
    version: '0.59.2',
    date: '12/11/2026',
    changements: [
      (
        type: _c,
        texte: 'Version web : la dernière version s\'ouvre dès le premier '
            'lancement (plus d\'ancienne copie gardée).',
      ),
    ],
  ),
  (
    version: '0.59.1',
    date: '12/11/2026',
    changements: [
      (
        type: _m,
        texte: 'Création : l\'aide explique le modificateur négatif sous 10 '
            '(9 et 8 = −1).',
      ),
      (
        type: _m,
        texte: 'Création : points, race, total et modificateur à droite, '
            'alignés d\'une caractéristique à l\'autre.',
      ),
    ],
  ),
  (
    version: '0.59.0',
    date: '12/11/2026',
    changements: [
      (
        type: _a,
        texte: 'Campagnes : créer un nouveau personnage au moment de rejoindre '
            'une campagne.',
      ),
      (
        type: _m,
        texte: 'Séance : un nouveau butin est caché aux PJ, le MJ le remplit '
            'puis le révèle.',
      ),
    ],
  ),
  (
    version: '0.58.1',
    date: '12/11/2026',
    changements: [
      (
        type: _m,
        texte: 'Création : la chance n\'a plus de boutons − et + (elle ne se '
            'répartit pas).',
      ),
      (
        type: _m,
        texte: 'Séance : plus d\'appui long pour les favoris, la fenêtre '
            '« Gérer les favoris » suffit.',
      ),
      (
        type: _c,
        texte: 'Séance : compagnons et invocations visent par défaut la '
            'première créature rencontrée.',
      ),
    ],
  ),
  (
    version: '0.58.0',
    date: '11/11/2026',
    changements: [
      (
        type: _a,
        texte: 'Séance : fenêtre « Gérer les favoris », toutes les actions par '
            'famille avec leur étoile.',
      ),
      (
        type: _m,
        texte: 'Séance sur téléphone (joueur) : en-tête et onglets réduits, '
            'plus de bouton pour quitter (retour suffit).',
      ),
      (
        type: _m,
        texte: 'Création : répartition des points par famille, avec aide, '
            'bonus de race et total plus lisibles.',
      ),
      (
        type: _m,
        texte: 'Chance : un jet qui ne dépend d\'aucune compétence du '
            'personnage.',
      ),
      (
        type: _c,
        texte: 'Séance : PV et fiche de l\'invocation d\'un autre PJ selon les '
            'permissions de la campagne.',
      ),
    ],
  ),
  (
    version: '0.57.0',
    date: '11/11/2026',
    changements: [
      (
        type: _m,
        texte: 'Séance : liste de gauche en deux parties, « Personnages » puis '
            '« Créatures rencontrées ».',
      ),
      (
        type: _a,
        texte: 'Séance : le joueur peut renvoyer son invocation avant la fin, '
            'après confirmation.',
      ),
      (
        type: _a,
        texte: 'Séance : une invocation à 0 PV se dissipe.',
      ),
    ],
  ),
  (
    version: '0.56.1',
    date: '11/11/2026',
    changements: [
      (
        type: _c,
        texte: 'Campagnes : après un changement de personnage, la nouvelle '
            'fiche est bien partagée avec le MJ.',
      ),
      (
        type: _c,
        texte: 'Séance : une fiche pas encore partagée est relue chaque '
            'minute côté MJ.',
      ),
    ],
  ),
  (
    version: '0.56.0',
    date: '11/11/2026',
    changements: [
      (
        type: _a,
        texte: 'Séance : les attaques du compagnon dans les dés de son maître, '
            'toucher calculé selon sa fiche (AdC, AdM, RANG).',
      ),
    ],
  ),
  (
    version: '0.55.1',
    date: '11/11/2026',
    changements: [
      (
        type: _c,
        texte: 'Séance : compagnons et familiers sans tour à eux, ils agissent '
            'au tour de leur maître (carte allumée avec la sienne).',
      ),
    ],
  ),
  (
    version: '0.55.0',
    date: '11/11/2026',
    changements: [
      (
        type: _a,
        texte: 'Bestiaire : une attaque faible pour les familiers, jeunes '
            'animaux, écuyer, petit automate et bouquetin.',
      ),
    ],
  ),
  (
    version: '0.54.0',
    date: '11/11/2026',
    changements: [
      (
        type: _a,
        texte: 'Séance : un sort d\'invocation fait entrer la créature dans la '
            'partie, sous son lanceur.',
      ),
      (
        type: _a,
        texte: 'Séance : tours d\'invocation restants sur la carte ; un de '
            'moins à chaque manche, disparue à 0.',
      ),
    ],
  ),
  (
    version: '0.53.0',
    date: '11/11/2026',
    changements: [
      (
        type: _a,
        texte: 'Séance : les compagnons entrent dans la partie (ajoutés par '
            'le MJ) : PV suivis, initiative, ordre de combat.',
      ),
      (
        type: _a,
        texte: 'Séance : détail d\'un compagnon avec « Compagnon de … » ; ses '
            'PV et sa fiche sont visibles de tous.',
      ),
    ],
  ),
  (
    version: '0.52.0',
    date: '11/11/2026',
    changements: [
      (
        type: _a,
        texte: 'Séance : compagnons et familiers qui se battent, en carte sous '
            'leur propriétaire (« Compagnon de … »), statistiques au toucher.',
      ),
    ],
  ),
  (
    version: '0.51.0',
    date: '11/11/2026',
    changements: [
      (
        type: _a,
        texte: 'Afflictions : Nécrose (aucun PV regagné), causée par le '
            'Toucher nécrotique.',
      ),
      (
        type: _a,
        texte: 'Glossaire des classes : inventaire de base reçu à la création.',
      ),
      (
        type: _m,
        texte: 'Invocations et familiers : statistiques dans une fenêtre, sans '
            'changer de page.',
      ),
      (
        type: _c,
        texte: 'Voie des morts-vivants : Serviteur permanent affiché comme '
            'option du rang 4 (plus de second rang 4).',
      ),
      (
        type: _c,
        texte: 'Requiem : relève 1d4 + INT morts-vivants.',
      ),
    ],
  ),
  (
    version: '0.50.0',
    date: '10/11/2026',
    changements: [
      (
        type: _a,
        texte: 'Types de dégâts : une icône par sous-type (épée, marteau, '
            'flèche, flamme, flocon, éclair).',
      ),
    ],
  ),
  (
    version: '0.49.2',
    date: '10/11/2026',
    changements: [
      (
        type: _c,
        texte: 'Règles système : types de dégâts alignés sur le glossaire.',
      ),
      (
        type: _c,
        texte: 'Esquive réussie : moitié des dégâts par défaut (aucun dégât '
            'seulement si l\'attaque le précise), aussi en séance.',
      ),
    ],
  ),
  (
    version: '0.49.1',
    date: '10/11/2026',
    changements: [
      (
        type: _c,
        texte: 'Types de dégâts : explication du jet d\'attaque et de '
            'l\'esquive, descriptions réécrites, sans sous-titre.',
      ),
      (
        type: _c,
        texte: 'Types de dégâts : feu, glace et foudre regroupés dans '
            '« Élémentaire ».',
      ),
    ],
  ),
  (
    version: '0.49.0',
    date: '10/11/2026',
    changements: [
      (
        type: _m,
        texte: 'Règles système : réécrites pour les débutants, avec des '
            'exemples.',
      ),
      (
        type: _a,
        texte: 'Règles système : le jeu en bref, vocabulaire et abréviations, '
            'campagne et séance.',
      ),
      (
        type: _a,
        texte: 'Règles système : créer un personnage, avec les DV, DM et DE de '
            'chaque race et classe.',
      ),
    ],
  ),
  (
    version: '0.48.1',
    date: '10/11/2026',
    changements: [
      (
        type: _c,
        texte:
            'Afflictions et types de dégâts : une carte par ligne, sur toute '
            'la largeur.',
      ),
      (
        type: _c,
        texte: 'Types de dégâts : descriptions complètes (RD retirée du total, '
            'minimum 0 ; armes du physique).',
      ),
    ],
  ),
  (
    version: '0.48.0',
    date: '10/11/2026',
    changements: [
      (
        type: _m,
        texte: 'Bestiaire : noms des créatures de classe et de race sans '
            'parenthèses ; leur origine en fin de ligne.',
      ),
      (
        type: _a,
        texte: 'Afflictions : ce qui peut les causer (compétences, créatures), '
            'jusqu\'à 4 cartes par ligne.',
      ),
      (
        type: _m,
        texte: 'Types de dégâts : cartes avec icône et couleur, comme les '
            'afflictions.',
      ),
    ],
  ),
  (
    version: '0.47.0',
    date: '10/11/2026',
    changements: [
      (
        type: _a,
        texte: 'Fiche : historique regroupé par séance (un cadre repliable par '
            'séance).',
      ),
      (
        type: _c,
        texte: 'Guerrier : Entraînement martial ajoute +1 par rang au '
            'modificateur d\'AdC (+2 au rang 2).',
      ),
      (
        type: _m,
        texte: 'Boucliers : limite de DEX possible sur un objet personnalisé ; '
            'la plus basse compte, son origine est affichée.',
      ),
      (
        type: _m,
        texte: 'Bestiaire : archétypes des compagnons (ex. aigle : rapide, '
            'volant), sans rang entre parenthèses.',
      ),
      (
        type: _m,
        texte: 'Afflictions : rangées par famille, une carte chacune.',
      ),
    ],
  ),
  (
    version: '0.46.0',
    date: '09/11/2026',
    changements: [
      (
        type: _a,
        texte: 'Web : version en ligne installable sur iPhone (Safari, « Sur '
            'l\'écran d\'accueil »), avec son icône.',
      ),
    ],
  ),
  (
    version: '0.45.0',
    date: '09/11/2026',
    changements: [
      (
        type: _a,
        texte: 'Séance : attaque sans jet (souffle, bond) sur un PJ : esquive '
            'de réaction contre la difficulté du MJ.',
      ),
      (
        type: _c,
        texte: 'Guerrier : Entraînement martial ajoute bien +RANG au toucher '
            'au contact ; Formation gérée.',
      ),
      (
        type: _m,
        texte: 'Guerrier : textes précisés (d12 pour toucher, aptitude de '
            'combat) et descriptions des voies.',
      ),
      (
        type: _m,
        texte: 'Voies : puces en points au lieu de flèches.',
      ),
      (
        type: _m,
        texte: 'Création : armes, instruments et langues maîtrisés à gauche ; '
            'points gardés pour plus tard.',
      ),
    ],
  ),
  (
    version: '0.44.0',
    date: '09/11/2026',
    changements: [
      (
        type: _a,
        texte:
            'Afflictions : empoisonné, en feu, saignement, effrayé, à terre, '
            'assourdi, endormi, paralysé, affaibli, charmé.',
      ),
    ],
  ),
  (
    version: '0.43.0',
    date: '09/11/2026',
    changements: [
      (
        type: _m,
        texte: 'Glossaire : armures permises par famille (légères, '
            'intermédiaires maximum, toutes).',
      ),
      (
        type: _c,
        texte: 'Glossaire : sur téléphone, un toucher sur une maîtrise ou une '
            'armure ouvre son détail.',
      ),
      (
        type: _a,
        texte: 'Équipements : famille (arme civile, commune, à poudre, armure '
            'légère…) et filtres par étiquette.',
      ),
      (
        type: _m,
        texte: 'Bestiaire : vraies familles au lieu de « Invocations », lien à '
            'la classe ou à la race, aide des stats.',
      ),
      (
        type: _c,
        texte: 'Séance : la CA d\'une créature n\'est plus jamais montrée aux '
            'PJ.',
      ),
      (
        type: _m,
        texte: 'Séance : attaques selon les armes équipées (distance, contact '
            'ou mains nues), sans attaque magique.',
      ),
    ],
  ),
  (
    version: '0.42.0',
    date: '09/11/2026',
    changements: [
      (
        type: _a,
        texte: 'Séance : situations à cocher, bonus et avantage appliqués aux '
            'jets, comme sur la page dé.',
      ),
      (
        type: _a,
        texte: 'Séance : avantages permanents et aptitudes maîtrisées en vert '
            '(ex. gnome : CHAN · avantage).',
      ),
      (
        type: _a,
        texte: 'Séance : toute action en favori (test de stat, aptitude, '
            'attaque, compétence, sort).',
      ),
      (
        type: _m,
        texte: 'Séance : résultat du jet plus lisible (grand total coloré, '
            'touché ou raté, détail).',
      ),
      (
        type: _m,
        texte: 'Séance : groupes ouverts selon le mode (combat : combat et '
            'compétences ; exploration : stats et aptitudes).',
      ),
      (
        type: _m,
        texte: 'Dés : le résultat de l\'animation reste affiché une seconde de '
            'plus.',
      ),
      (
        type: _a,
        texte: 'Séance : lieu, début de combat et montée de niveau notés dans '
            'le récapitulatif de la séance.',
      ),
      (
        type: _m,
        texte: 'Historique du personnage : jets de séance au lieu des lancers '
            'de la page dé.',
      ),
    ],
  ),
  (
    version: '0.41.0',
    date: '08/11/2026',
    changements: [
      (
        type: _m,
        texte: 'Permissions de campagne : les droits des PJ rangés en « Hors '
            'séance » et « Pendant la séance ».',
      ),
      (
        type: _a,
        texte: 'Séance : le MJ peut cacher la carte d\'un butin aux PJ, puis '
            'la montrer.',
      ),
      (
        type: _a,
        texte: 'Séance : compétences et sorts favoris (appui long ou étoile), '
            'réunis en tête du panneau.',
      ),
    ],
  ),
  (
    version: '0.40.1',
    date: '08/11/2026',
    changements: [
      (
        type: _m,
        texte: 'Création : kits retouchés (armure matelassée du druide et du '
            'voleur, marteau de guerre de l\'ingénieur, sans rations).',
      ),
    ],
  ),
  (
    version: '0.40.0',
    date: '08/11/2026',
    changements: [
      (
        type: _m,
        texte: 'Création : inventaires de base revus avec le nouveau catalogue '
            '(rapière, écu, munitions, sac à dos…).',
      ),
    ],
  ),
  (
    version: '0.39.0',
    date: '08/11/2026',
    changements: [
      (
        type: _a,
        texte: 'Séance : l\'heure de chaque message (et sa date s\'il n\'est '
            'pas du jour).',
      ),
      (
        type: _a,
        texte: 'Dés : animation d\'un dé qui roule à chaque lancer, page dé et '
            'séance.',
      ),
    ],
  ),
  (
    version: '0.38.0',
    date: '08/11/2026',
    changements: [
      (
        type: _m,
        texte: 'Séance : PV des joueurs envoyés en 2 s en combat, 15 s en '
            'exploration.',
      ),
      (
        type: _m,
        texte: 'Séance : présence signalée toutes les 3 min ; un jet de dés '
            'récent compte aussi.',
      ),
      (
        type: _m,
        texte: 'Séance : seuls les 50 derniers jets et les messages de la '
            'séance sont suivis en direct.',
      ),
      (
        type: _a,
        texte: 'Messages : bouton « Messages des séances précédentes ».',
      ),
      (
        type: _m,
        texte: 'Séance : un changement de PV n\'écrit plus que les PV '
            '(moins d\'appels à Firebase).',
      ),
    ],
  ),
  (
    version: '0.37.0',
    date: '08/11/2026',
    changements: [
      (type: _a, texte: 'Catalogue : la rapière.'),
      (
        type: _a,
        texte: 'Catalogue : 26 objets de marchand (lanterne, torche, tente, '
            'rations, grappin, munitions…).',
      ),
      (
        type: _c,
        texte: 'Séance : le lieu est gardé d\'une séance à la suivante.',
      ),
    ],
  ),
  (
    version: '0.36.0',
    date: '07/11/2026',
    changements: [
      (
        type: _a,
        texte: 'Catalogue : 13 armes (dague, lance, hallebarde, arbalètes, '
            'tromblon…).',
      ),
      (
        type: _a,
        texte: 'Catalogue : 8 armures (matelassée, cuir clouté, écailles, '
            'demi-plaque, heaume, écu, pavois…).',
      ),
    ],
  ),
  (
    version: '0.35.1',
    date: '07/11/2026',
    changements: [
      (
        type: _c,
        texte: 'Séance : la pastille des messages non lus se voit aussi sur '
            'téléphone (onglet Dés).',
      ),
      (
        type: _c,
        texte:
            'Séance : seule la conversation affichée est marquée lue ; le MJ '
            'voit les non-lus de chaque joueur.',
      ),
    ],
  ),
  (
    version: '0.35.0',
    date: '07/11/2026',
    changements: [
      (
        type: _a,
        texte: 'Création : un inventaire de base pour chaque classe, que le '
            'joueur peut refuser.',
      ),
    ],
  ),
  (
    version: '0.34.0',
    date: '07/11/2026',
    changements: [
      (
        type: _m,
        texte: 'Maîtrises et restrictions plus lisibles (armes, armures, '
            'interdits, malus) sur la fiche, le glossaire et la création.',
      ),
      (
        type: _m,
        texte: 'Maîtrises : le survol d\'un groupe montre les armes du '
            'catalogue concernées.',
      ),
    ],
  ),
  (
    version: '0.33.0',
    date: '07/11/2026',
    changements: [
      (
        type: _a,
        texte: 'Maîtrises d\'armes selon la classe et la race : −5 au toucher '
            'avec une arme non maîtrisée.',
      ),
      (
        type: _a,
        texte: 'Restrictions : armure ou arme interdite par la classe ou la '
            'race, équipement refusé.',
      ),
      (
        type: _a,
        texte: 'Création : inventaire de base de la classe, à remplir dans '
            'classes.json.',
      ),
      (
        type: _a,
        texte: 'Butin : curseurs pour choisir l\'argent et la quantité '
            'd\'objets à prendre.',
      ),
      (
        type: _c,
        texte: 'Savoirs : les maîtrises données par les compétences comptent '
            'aux jets.',
      ),
    ],
  ),
  (
    version: '0.32.0',
    date: '07/11/2026',
    changements: [
      (
        type: _a,
        texte: 'Séance : butins créés par le MJ dans le menu de gauche, où '
            'les PJ prennent argent et objets.',
      ),
      (
        type: _a,
        texte: 'Séance : un PJ envoie un objet non équipé à un autre PJ, '
            'discrètement s\'il le veut.',
      ),
      (
        type: _a,
        texte: 'Séance : le MJ donne un nom à une séance (Séance 3 - Nom).',
      ),
      (
        type: _a,
        texte: 'Séance : groupes Sorts et Compétences dans les jets, avec '
            'le détail de chaque compétence.',
      ),
      (
        type: _m,
        texte: 'Séance : toucher raté, la CA de la cible reste cachée.',
      ),
      (
        type: _m,
        texte: 'Écritures espacées : 10 secondes pour un PJ, 3 secondes '
            'pour le MJ.',
      ),
    ],
  ),
  (
    version: '0.31.0',
    date: '07/11/2026',
    changements: [
      (
        type: _a,
        texte: 'Compétences : chaque voie et chaque groupe se réduit en '
            'touchant son en-tête.',
      ),
      (
        type: _a,
        texte: 'Séance : le MJ choisit la puissance de l\'objet aléatoire.',
      ),
      (
        type: _a,
        texte: 'Notes de séances : date de chaque séance, modifiable par '
            'le MJ.',
      ),
      (
        type: _m,
        texte: 'Notes de séances : interface revue, séances passées '
            'réduites, bouton Enregistrer plus clair.',
      ),
      (
        type: _m,
        texte: 'Glossaire : voies des classes, races et créatures au style '
            'de la répartition des points.',
      ),
      (
        type: _c,
        texte: 'Séance : la CA des PJ et des anciennes créatures est '
            'connue pour comparer les attaques.',
      ),
      (
        type: _c,
        texte: 'Séance : une attaque non comparée dit pourquoi (sans cible, '
            'CA inconnue).',
      ),
    ],
  ),
  (
    version: '0.30.0',
    date: '07/11/2026',
    changements: [
      (
        type: _a,
        texte: 'Glossaire : texte copiable et onglet Afflictions & effets.',
      ),
      (
        type: _a,
        texte: 'Armes personnalisées : élément des dégâts (feu, glace…) '
            'et affliction.',
      ),
      (
        type: _a,
        texte: 'Campagne : les PJ lisent les récapitulatifs des séances '
            'écrits par le MJ.',
      ),
      (
        type: _a,
        texte: 'Séance : lieu défini par le MJ, mode bien visible dans '
            'l\'en-tête.',
      ),
      (
        type: _a,
        texte: 'Séance : attaque comparée à la CA de la cible (touché ou '
            'raté) et alerte à la 2e attaque du tour.',
      ),
      (
        type: _a,
        texte: 'Séance : montée de niveau sur autorisation du MJ.',
      ),
      (
        type: _a,
        texte: 'Séance : le MJ peut tirer un objet aléatoire et le donner '
            'à un PJ.',
      ),
      (
        type: _m,
        texte: 'Séance : logs séparés par combat et exploration, avec '
            'l\'heure de chaque lancer.',
      ),
      (
        type: _m,
        texte: 'Séance : boutons de dés regroupés (combat, statistiques, '
            'aptitudes), jets libres réservés au MJ.',
      ),
      (
        type: _m,
        texte: 'Séance : menu de droite plus visible (titre, icônes, '
            'filet or).',
      ),
      (
        type: _m,
        texte: 'Compétences : aptitudes à droite des voies sur grand écran, '
            '« Déjà acquis » plus aéré.',
      ),
      (
        type: _c,
        texte: 'Création : {precision} remplacé par la sélection.',
      ),
    ],
  ),
  (
    version: '0.29.0',
    date: '07/11/2026',
    changements: [
      (
        type: _a,
        texte: 'Fiche : petite fenêtre au survol de chaque statistique, '
            'aux couleurs de la charte.',
      ),
      (
        type: _a,
        texte: 'Création : une phrase d\'explication pour chaque '
            'caractéristique.',
      ),
      (
        type: _a,
        texte: 'Compétences : panneau « Déjà acquis » avec tout ce que '
            'le personnage possède.',
      ),
      (
        type: _a,
        texte: 'Choix d\'une arme ou d\'un instrument : ses statistiques '
            'sont affichées (ex. Outils de nain).',
      ),
      (
        type: _m,
        texte: 'Compétences : voie raciale et voies de classe bien '
            'séparées, avec des en-têtes colorés.',
      ),
      (
        type: _m,
        texte: 'Séance : l\'onglet Historique devient Logs, avec une icône '
            'par type de lancer.',
      ),
      (
        type: _m,
        texte: 'Séance : résultat final mis en avant, bonus et malus '
            'en couleur dans les logs.',
      ),
      (
        type: _m,
        texte: 'Séance : les créatures ont l\'icône de leur famille, '
            'comme dans le bestiaire.',
      ),
    ],
  ),
  (
    version: '0.28.0',
    date: '04/11/2026',
    changements: [
      (
        type: _a,
        texte: 'Hors connexion : personnages, dés et glossaire utilisables '
            'sans internet (campagnes en ligne seulement).',
      ),
      (
        type: _a,
        texte: 'Séance : onglets Glossaire et Séances précédentes pour le MJ.',
      ),
      (
        type: _a,
        texte: 'Séance : messagerie privée entre le MJ et chaque PJ.',
      ),
      (
        type: _a,
        texte: 'Dégâts : type précisé (physique par défaut), RD de la cible '
            'retirée.',
      ),
      (
        type: _m,
        texte: 'Séance : liseré rouge en combat, vert en exploration.',
      ),
      (
        type: _m,
        texte: 'Taille des menus de la séance : Étroit, Normal ou Large.',
      ),
      (
        type: _m,
        texte: 'Hors séance : inventaire et compétences restent consultables '
            'si le MJ verrouille les modifications.',
      ),
      (
        type: _m,
        texte: 'Campagnes : menu latéral gardé, paramètres visibles des PJ, '
            'bouton pour copier le code, niveau de départ retiré.',
      ),
      (
        type: _m,
        texte: 'Inventaire : Plastron 0/1, Casque 0/1, Bijoux 0/2.',
      ),
      (
        type: _c,
        texte: 'Le message de séance se ferme quand on rejoint la séance.',
      ),
    ],
  ),
  (
    version: '0.27.0',
    date: '04/11/2026',
    changements: [
      (
        type: _a,
        texte: 'Séance : icône sur la carte d\'un joueur pas connecté ou pas '
            'dans la séance.',
      ),
    ],
  ),
  (
    version: '0.26.0',
    date: '04/11/2026',
    changements: [
      (
        type: _a,
        texte: 'Séance : les dégâts lancés sont retirés des PV de la cible.',
      ),
      (
        type: _m,
        texte: 'Cible par défaut : la première créature pour un PJ, le '
            'premier PJ pour une créature.',
      ),
      (
        type: _c,
        texte: 'Cartes de la séance : PV, PM et PE à jour en direct.',
      ),
    ],
  ),
  (
    version: '0.25.0',
    date: '03/11/2026',
    changements: [
      (
        type: _c,
        texte: 'Fiche : plus de rectangle gris en revenant sur l\'onglet Fiche '
            'après avoir défilé.',
      ),
      (
        type: _m,
        texte: 'Séance : bouton pour clôturer ou quitter en haut à droite.',
      ),
      (
        type: _a,
        texte: 'Séance : choix de la cible des attaques et des sorts, notée '
            'dans l\'historique.',
      ),
      (
        type: _a,
        texte: 'Séance : sorts dans le lancer de dés (coût dépensé, dés '
            'lancés).',
      ),
    ],
  ),
  (
    version: '0.24.2',
    date: '03/11/2026',
    changements: [
      (
        type: _c,
        texte: 'Version web des releases : la connexion au compte fonctionne.',
      ),
    ],
  ),
  (
    version: '0.24.1',
    date: '03/11/2026',
    changements: [
      (
        type: _m,
        texte: 'Séance : la carte de celui dont c\'est le tour ressort en or.',
      ),
      (
        type: _m,
        texte: 'Historique : jets au nom de la créature ou du personnage, '
            'sans révéler un nom caché.',
      ),
    ],
  ),
  (
    version: '0.24.0',
    date: '03/11/2026',
    changements: [
      (
        type: _m,
        texte: 'Séance : les onglets s\'ouvrent au centre, cartes et dés '
            'restent visibles ; Créatures = bestiaire complet.',
      ),
      (
        type: _a,
        texte: 'Séance : fiche complète au centre (compétences, sorts, '
            'inventaire, points restants).',
      ),
      (
        type: _a,
        texte: 'MJ : modifier la fiche et l\'inventaire d\'un personnage '
            'pendant la séance.',
      ),
      (
        type: _a,
        texte: 'Dés : jets d\'attaque du personnage ou de la créature '
            'sélectionnée.',
      ),
      (
        type: _m,
        texte: 'Cartes : PV, PM et PE avec icônes et couleurs, initiative '
            'en combat.',
      ),
      (
        type: _a,
        texte: 'Paramètres : permissions des PJ et taille de chaque portion.',
      ),
    ],
  ),
  (
    version: '0.23.0',
    date: '03/11/2026',
    changements: [
      (
        type: _a,
        texte: 'Séance : tableau de bord en 3 portions (cartes, détail, dés), '
            'Créatures, Règles système, Paramètres.',
      ),
      (
        type: _a,
        texte: 'Combat : tours par initiative, passer son tour, tour '
            'précédent (MJ) ; mode exploration sans tours.',
      ),
      (
        type: _a,
        texte: 'MJ : créatures ajoutées à la partie, carte ou nom cachés aux '
            'PJ, suivi de leurs PV.',
      ),
      (
        type: _a,
        texte: 'Jets de séance : pour tous, pour un seul PJ, cachés aux '
            'autres ou même à soi (MJ seul).',
      ),
      (
        type: _a,
        texte: 'PJ : notes personnelles pour la séance.',
      ),
    ],
  ),
  (
    version: '0.22.0',
    date: '03/11/2026',
    changements: [
      (
        type: _a,
        texte: 'Campagnes : parties à plusieurs menées par un maître du jeu '
            '(compte requis).',
      ),
      (
        type: _a,
        texte: 'MJ : création en 4 étapes (nom, script importable, notes, '
            'paramètres) et page à onglets.',
      ),
      (
        type: _a,
        texte: 'Invitation par code (LOUP-4827) : le joueur choisit son '
            'personnage, le MJ accepte sa demande.',
      ),
      (
        type: _a,
        texte: 'Séances : le MJ démarre la séance, les joueurs sont '
            "avertis dans l'app.",
      ),
      (
        type: _a,
        texte: 'Fiches des joueurs visibles par le MJ (et entre joueurs '
            'selon les paramètres).',
      ),
    ],
  ),
  (
    version: '0.21.3',
    date: '03/11/2026',
    changements: [
      (
        type: _m,
        texte: 'Synchronisation : envois automatiques espacés de 5 secondes, '
            'modifications regroupées entre deux envois.',
      ),
    ],
  ),
  (
    version: '0.21.2',
    date: '03/11/2026',
    changements: [
      (
        type: _m,
        texte:
            "Dé d'endurance du demi-orque, du draconien et du nain : d8 → d6.",
      ),
    ],
  ),
  (
    version: '0.21.1',
    date: '03/11/2026',
    changements: [
      (
        type: _m,
        texte: 'Sorts raciaux des classes physiques (Cri sauvage, Visage '
            'impensable) payés en PE au même coût.',
      ),
    ],
  ),
  (
    version: '0.21.0',
    date: '03/11/2026',
    changements: [
      (
        type: _a,
        texte: "Endurance : dé d'endurance (DE) et points d'endurance (PE) "
            'pour les classes physiques et hybrides.',
      ),
      (
        type: _m,
        texte: 'Classes physiques sans mana, lanceurs de sorts sans endurance '
            '(croix sur le dé absent) ; hybrides : PM + PE.',
      ),
      (
        type: _a,
        texte: "Races : dé d'endurance (d8 demi-orque, draconien, nain ; "
            'd4 gnome ; d6 les autres).',
      ),
      (
        type: _a,
        texte: 'Coûts en PE de 38 compétences ; section Endurance sur la '
            'page Lancer de dé.',
      ),
      (
        type: _a,
        texte: 'Fiche : jauge des PE, repos et montée de niveau avec le dé '
            "d'endurance.",
      ),
      (
        type: _m,
        texte: "Puits d'arcane (haut-elfe) selon la classe : PM pour les "
            'lanceurs, PV pour les physiques, au choix pour les hybrides.',
      ),
    ],
  ),
  (
    version: '0.20.0',
    date: '03/11/2026',
    changements: [
      (
        type: _a,
        texte: 'Univers : personnages, classes, races et voies rattachés au '
            "médiéval fantastique, en vue d'autres univers."
      ),
    ],
  ),
  (
    version: '0.19.2',
    date: '03/11/2026',
    changements: [
      (type: _m, texte: "Moine : dé de vie inchangé (au lieu d'augmenté)."),
      (
        type: _m,
        texte:
            "Prêtre : lanceur de sorts (au lieu d'hybride), dé de vie diminué."
      ),
      (
        type: _m,
        texte:
            'Chevalier, Duelliste et guerrier, À couvert : un seul bonus de CA (+3, +5 avec Égide).'
      ),
      (
        type: _m,
        texte: 'Voleur, Riposte : après une attaque ratée contre le voleur.'
      ),
    ],
  ),
  (
    version: '0.19.1',
    date: '02/11/2026',
    changements: [
      (
        type: _m,
        texte:
            'Historique : 100 lancers de dés gardés au plus par personnage (les plus anciens sont effacés).'
      ),
    ],
  ),
  (
    version: '0.19.0',
    date: '02/11/2026',
    changements: [
      (
        type: _a,
        texte:
            'Compte : bloc Synchronisation avec la date de la dernière synchronisation.'
      ),
      (
        type: _a,
        texte:
            'Méthode de sauvegarde : automatique (à chaque modification, à chaque lancer de dé) ou manuelle.'
      ),
      (
        type: _a,
        texte:
            "Modifications en attente gardées sur l'appareil, envoyées par « Synchroniser maintenant »."
      ),
    ],
  ),
  (
    version: '0.18.0',
    date: '02/11/2026',
    changements: [
      (
        type: _a,
        texte:
            'Compte (menu) : connexion par e-mail ou Google, mot de passe oublié, suppression du compte.'
      ),
      (
        type: _a,
        texte:
            'Sauvegarde en ligne : personnages retrouvés sur tous tes appareils, mis à jour en direct.',
      ),
      (
        type: _a,
        texte:
            "Sans compte, rien ne change ; à la connexion, les fiches de l'appareil sont envoyées sur le compte.",
      ),
      (
        type: _a,
        texte:
            'Menu : état de la synchronisation sous le nombre de personnages.'
      ),
    ],
  ),
  (
    version: '0.17.1',
    date: '02/11/2026',
    changements: [
      (
        type: _c,
        texte:
            'Téléphone : la cible, les flèches et les épées du cadre guerrier sont retirées (elles cachaient les infos).'
      ),
    ],
  ),
  (
    version: '0.17.0',
    date: '01/11/2026',
    changements: [
      (
        type: _a,
        texte:
            'Invocations et compagnons : bouton « Statistiques » vers leur fiche (PV seuls pour les non-combattants).'
      ),
      (
        type: _a,
        texte:
            'Transformations : formes au choix du druide et des élémentaires, avec bonus temporaires et attaques sur la page dé.'
      ),
      (
        type: _a,
        texte:
            'Agrandissement : +4 FOR, +4 CON, −2 DEX ; section « Effets reçus » pour les sorts lancés par un allié.'
      ),
      (
        type: _m,
        texte:
            'Invocations : durée INT + 1d6 tours, requiem INT + 1d4 morts-vivants, compagnon géant du rôdeur 1d8.'
      ),
      (
        type: _m,
        texte:
            "Bestiaire : 51 fiches d'invocations et de compagnons, élémentaire de glace, statistiques du zombie."
      ),
    ],
  ),
  (
    version: '0.16.0',
    date: '30/10/2026',
    changements: [
      (
        type: _m,
        texte:
            'Inventaire : objet du catalogue ou donné verrouillé (seuls origine, précision et quantité changent).'
      ),
      (
        type: _a,
        texte:
            "Inventaire : bouton « Éditer l'objet » ; un objet édité devient personnalisé (clé à molette)."
      ),
      (
        type: _a,
        texte:
            "Bourse : commentaire sur les paiements, recettes et corrections (noté dans l'historique)."
      ),
      (
        type: _m,
        texte:
            'Répartition des points : compteur fixé en haut, toujours visible.'
      ),
      (
        type: _m,
        texte:
            'Répartition des points : connaissances, aptitudes, maîtrises et sorts dans des cadres séparés.'
      ),
      (
        type: _m,
        texte:
            'Préférences par défaut : menu latéral ouvert (grand écran), connaissances et aptitudes cachées sur la page dé.'
      ),
      (
        type: _a,
        texte:
            'Bestiaire : statistiques (CA, PV, initiative, modificateurs, attaques) ; loup, loup alpha, ours noir, ours-hibou.'
      ),
      (
        type: _a,
        texte:
            'Bestiaire : ours brun complété ; dragon juvénile, jeune dragon, dragon adulte et dragon ancien (souffle, coup de queue).'
      ),
      (
        type: _c,
        texte:
            'Bestiaire : morsure du dragon adulte à +12 ; dragon générique retiré.'
      ),
      (
        type: _m,
        texte:
            "Règle : l'initiative = valeur de DEX + bonus d'initiative ; plus de jet à lancer."
      ),
      (
        type: _a,
        texte:
            'Bestiaire : 28 créatures (gobelins, bandits, fées, élémentaires, golem, géant, manticore…).'
      ),
    ],
  ),
  (
    version: '0.15.0',
    date: '29/10/2026',
    changements: [
      (
        type: _m,
        texte:
            "Refonte de la défense : CA = 10 + armure + DEX (limitée par l'armure), une seule esquive."
      ),
      (
        type: _a,
        texte:
            'Armures : limite de DEX (cuir +3, cotte de mailles +2, plaques +1) ; 3 armures au catalogue.'
      ),
      (
        type: _a,
        texte:
            "Page dé : jet d'esquive (contre ce qui n'a pas de jet d'attaque)."
      ),
      (
        type: _m,
        texte:
            "Fiche : CA et les 5 résistances ; l'esquive est un jet (1d20 + DEX limitée + bonus)."
      ),
      (
        type: _m,
        texte:
            'Règles particulières : seul le niveau le plus élevé est affiché (Style barbaresque).'
      ),
      (
        type: _m,
        texte:
            "Bonus d'esquive CaC / distance / magie devenus de la CA contre ce type d'attaque."
      ),
      (
        type: _c,
        texte:
            'Draconien : le cuir de dragon donne sa RD (feu, glace ou foudre), +2 puis +4.'
      ),
    ],
  ),
  (
    version: '0.14.0',
    date: '29/10/2026',
    changements: [
      (
        type: _m,
        texte:
            'Statistique Charisme (CHA) renommée Mental (MEN) : force mentale, conviction, résistance à la peur.'
      ),
      (
        type: _m,
        texte: 'Personnages existants : leur CHA est repris tel quel en MEN.'
      ),
      (
        type: _m,
        texte:
            'Persuasion, commandement et séduction passent en SOC (meneur, général, noblesse, charme, troubadour…).'
      ),
    ],
  ),
  (
    version: '0.13.0',
    date: '28/10/2026',
    changements: [
      (
        type: _a,
        texte:
            'Nécromancien : 4 voies adaptées (mort, morts-vivants, invocation, rituels).'
      ),
      (
        type: _a,
        texte:
            'Rituels du sang : PV dépensés retirés au lancement, épée sanguine (1d6 + INT).'
      ),
      (
        type: _a,
        texte: 'Marque de sang : +2d6 + INT ajoutés au prochain jet de dégâts.'
      ),
      (
        type: _c,
        texte:
            'Diablotin et molosse : dégâts de la créature sans l\'INT, et jet de durée.'
      ),
    ],
  ),
  (
    version: '0.12.0',
    date: '28/10/2026',
    changements: [
      (
        type: _a,
        texte:
            'Voleur : 4 voies adaptées (assassin, bretteur, roublard, séducteur).'
      ),
      (
        type: _a,
        texte:
            'Voleur : attaques de compétence (coupe-jarret, riposte, botte secrète, dague de verre).'
      ),
      (
        type: _a,
        texte:
            'Voleur : outils de crochetage et kit de déguisement ajoutés à l\'inventaire.'
      ),
    ],
  ),
  (
    version: '0.11.0',
    date: '28/10/2026',
    changements: [
      (
        type: _a,
        texte:
            'Rôdeur : 4 voies adaptées (archer, chasseur, animaux, trappeur).'
      ),
      (
        type: _a,
        texte:
            'Page dé : groupe « Dégâts à distance » (proie favorite, gros gibier, affût).'
      ),
      (
        type: _a,
        texte:
            'Savoirs : avantage donné par une compétence (Survivaliste : Survie).'
      ),
      (
        type: _a,
        texte: 'Points vitaux : attaque à distance avec +1d6 + PER aux dégâts.'
      ),
    ],
  ),
  (
    version: '0.10.0',
    date: '28/10/2026',
    changements: [
      (
        type: _a,
        texte: 'Prêtre : 4 voies adaptées (soins, paladin, divin, inquisiteur).'
      ),
      (
        type: _a,
        texte:
            'Bénédiction : 3 états au choix (arme, armure, personne), +2 avec Lien vital.'
      ),
      (
        type: _a,
        texte:
            'Sorts : boutons de dégâts ×2 (Lumière sacrée) et ÷2 si esquivé (Courroux céleste).'
      ),
      (
        type: _a,
        texte:
            "Justice divine : attaque de l'arme divine, 5 PM retirés à chaque attaque."
      ),
    ],
  ),
  (
    version: '0.9.0',
    date: '28/10/2026',
    changements: [
      (type: _a, texte: 'Moine : 4 voies adaptées (ki, runes, ninja, poing).'),
      (
        type: _a,
        texte:
            'Attaques à mains nues : Déferlement de coups, Uppercut et Lutte sans arme.'
      ),
      (
        type: _a,
        texte:
            'Dé de mana dans les jets : Frappe de ki, Méditation (ajoutée aux PM), Kenn-do-ha.'
      ),
      (
        type: _a,
        texte:
            'Rune de précision : critique sur 18-20 et échec critique sur 1-2 pour les attaques.'
      ),
      (
        type: _m,
        texte:
            'Lancer un sort qui a un état l\'active tout seul (Frappe de ki, Mur d\'air).'
      ),
      (
        type: _m,
        texte:
            'Mains nues : dé de 1d6 (Pugilat) puis 1d8 (Poing de fer), +RANG au toucher.'
      ),
    ],
  ),
  (
    version: '0.8.2',
    date: '27/10/2026',
    changements: [
      (
        type: _m,
        texte:
            'Lancer de dé : le niveau du personnage s\'affiche dans la liste (après la classe).'
      ),
    ],
  ),
  (
    version: '0.8.1',
    date: '26/10/2026',
    changements: [
      (
        type: _m,
        texte:
            'Éclat des arcanes, niveau 3 (rang 5) : 3d4 + INT dégâts magiques (au lieu de + AdM).'
      ),
    ],
  ),
  (
    version: '0.8.0',
    date: '26/10/2026',
    changements: [
      (
        type: _a,
        texte:
            'Magicien : 7 voies adaptées, 25 sorts typés avec coût en mana et jet d\'attaque magique.'
      ),
      (
        type: _a,
        texte:
            'Boule de feu modulable : une carte par puissance (1d6 à 5d6, coût du rang choisi).'
      ),
      (
        type: _a,
        texte:
            'Fiche : ligne « Résistances » (RD physique, magique, feu, glace, foudre).'
      ),
      (
        type: _a,
        texte:
            'Magicien : focaliseur au choix (−1 PM sur les sorts des arcanes, sort stocké 1×/jour).'
      ),
      (
        type: _a,
        texte:
            'Magicien : Archimage (+2 INT, +2 AdM, titre), élémentaires, mur d\'air, cercle de protection.'
      ),
      (
        type: _m,
        texte:
            'Éclat des arcanes : dégâts qui grandissent avec le rang (1d4, 2d4, 3d4 + AdM).'
      ),
    ],
  ),
  (
    version: '0.7.1',
    date: '26/10/2026',
    changements: [
      (
        type: _m,
        texte:
            'Types ajoutés aux sorts des races : Cri sauvage (illusion), Visage impensable (transformation, contrôle mental).'
      ),
    ],
  ),
  (
    version: '0.7.0',
    date: '26/10/2026',
    changements: [
      (
        type: _a,
        texte:
            'Sorts : 8 types (offensif, support, transformation, invocation, illusion, contrôle physique, contrôle mental, utilitaire).'
      ),
      (
        type: _a,
        texte:
            'Étiquette colorée du type sur chaque sort (fiche, page dé, Glossaire, création).'
      ),
      (
        type: _a,
        texte:
            'Glossaire › Compétences : filtre par type de sort, cumulable avec les autres.'
      ),
      (
        type: _m,
        texte:
            'Ingénieur, Bidouillage : l\'amélioration d\'une arme peut être changée (10 pa).'
      ),
    ],
  ),
  (
    version: '0.6.1',
    date: '26/10/2026',
    changements: [
      (
        type: _m,
        texte: 'Ingénieur, Bidouillage : une seule amélioration par arme.'
      ),
      (
        type: _m,
        texte:
            'Glossaire › Compétences : les catégories cochées se cumulent (ex. Sorts + Dégâts).'
      ),
      (type: _c, texte: 'Menu fixe : plus de blanc dans les coins arrondis.'),
    ],
  ),
  (
    version: '0.6.0',
    date: '26/10/2026',
    changements: [
      (
        type: _a,
        texte:
            'Écran « Nouveautés » : liste des versions et de leurs modifications.'
      ),
      (
        type: _m,
        texte: 'Le numéro de version en bas du menu ouvre les nouveautés.'
      ),
    ],
  ),
  (
    version: '0.5.0',
    date: '26/10/2026',
    changements: [
      (
        type: _a,
        texte: 'Descriptions d\'ambiance des 8 races (Glossaire › Races).'
      ),
      (
        type: _m,
        texte:
            'Draconiens : histoire précisée (anciens esclaves des dragons, libérés depuis quelques siècles).'
      ),
    ],
  ),
  (
    version: '0.4.0',
    date: '26/10/2026',
    changements: [
      (
        type: _a,
        texte: 'Descriptions d\'ambiance des 12 classes (Glossaire › Classes).'
      ),
      (
        type: _a,
        texte:
            'Origine du pouvoir affichée pour les 6 classes de lanceurs de sorts.'
      ),
      (
        type: _m,
        texte:
            'Anciennes notes et citations retirées des descriptions de classes.'
      ),
    ],
  ),
  (
    version: '0.3.0',
    date: '26/10/2026',
    changements: [
      (
        type: _a,
        texte: 'Fiche : icône sur les cartes PV (cœur) et PM (goutte).'
      ),
      (
        type: _a,
        texte:
            'Fiche : commentaire facultatif sur une dépense ou un gain de PV / PM, noté dans l\'historique.'
      ),
      (
        type: _m,
        texte:
            'Fiche : boutons de dépense (rouge) et de gain (vert / bleu) colorés, avec icône.'
      ),
    ],
  ),
  (
    version: '0.2.0',
    date: '25/10/2026',
    changements: [
      // 25/10
      (
        type: _a,
        texte: 'Numéro de version en bas du menu latéral et dans À propos.'
      ),
      (type: _a, texte: 'Icône « pistolet » pour les armes à poudre.'),
      (type: _a, texte: 'Canon à mains au catalogue (3d10, 50 m, 50 pa).'),
      (
        type: _a,
        texte:
            'Ingénieur : 4 voies adaptées (potions du jour, Bidouiller, Pistoléro, golem…).'
      ),
      (
        type: _m,
        texte:
            'Armes à feu : pas de DEX aux dégâts, sauf avec Expertise de la poudre.'
      ),
      (
        type: _a,
        texte:
            'Guerrier : 4 voies adaptées (À couvert, postures, Coup de boucher, Ambidextrie…).'
      ),
      (
        type: _a,
        texte:
            'Druide : 4 voies adaptées (animal de compagnie, 13 sorts, peau d\'écorce…).'
      ),
      (
        type: _a,
        texte:
            'Chevalier : arme familiale, écuyer, titre de noblesse, cavalerie, duel, commandement.'
      ),
      (
        type: _m,
        texte:
            '« DEF » remplacé par « CA » dans les classes, les races et les règles.'
      ),
      (
        type: _a,
        texte:
            'Usages limités (par combat, par jour, par aventure) avec boutons de remise à zéro.'
      ),
      (
        type: _a,
        texte:
            'Préférences : dé par défaut et affichage des groupes de la page dé.'
      ),
      (
        type: _a,
        texte:
            'Glossaire : onglet « Connaissances & Aptitudes », filtres par famille et par stat.'
      ),
      (
        type: _a,
        texte:
            '59 savoirs et savoir-faire (une connaissance par race, un savoir-faire par artisanat).'
      ),
      (
        type: _a,
        texte:
            'Page dé : catégories Combat, Connaissances, Aptitudes ; jets de savoirs (+5 / −5).'
      ),
      (
        type: _m,
        texte:
            'Page dé : groupes repliables, textes longs sur plusieurs lignes, situations à gauche.'
      ),
      (
        type: _c,
        texte:
            'Choix multiples (golem, Vagabond) : les options cochées s\'affichent de nouveau.'
      ),
      (
        type: _c,
        texte:
            'Choix multiples : plantage du calcul des objets à recevoir corrigé.'
      ),
      // 24/10
      (
        type: _a,
        texte:
            'Dé libre au choix (D4 à D100), avantage / désavantage pour tous les dés.'
      ),
      (
        type: _a,
        texte:
            'Équipements : catégorie « Instruments » et 5 instruments de musique.'
      ),
      (
        type: _a,
        texte:
            'Glossaire : Classes, Races, Compétences, Équipements et Bestiaire en onglets.'
      ),
      (
        type: _a,
        texte: '22 sorts mineurs (rang 0), achetés comme une aptitude.'
      ),
      (
        type: _a,
        texte:
            'Déplacement : 10 m par action de mouvement, affiché sur la fiche.'
      ),
      (
        type: _a,
        texte:
            'Barbare et barde adaptés (rage, Vagabond, musique, acrobaties…).'
      ),
      (
        type: _a,
        texte:
            'Sorts : étiquettes mana, dégâts, soin, effet, et jet de réussite.'
      ),
      (
        type: _a,
        texte: 'Cadres de personnage décorés et animés selon la classe.'
      ),
      (
        type: _a,
        texte: 'Emblème de la race dans le cercle des cartes de personnage.'
      ),
      (
        type: _a,
        texte:
            'Icônes dessinées pour les équipements (épée, arc, pioche, plastron…).'
      ),
      (
        type: _m,
        texte:
            'Attaques de compétence : jet d\'attaque et jet de dégâts séparés.'
      ),
      (
        type: _m,
        texte:
            'Polyvalence de l\'humain : choix des rangs d\'autres classes refait.'
      ),
      (
        type: _c,
        texte:
            'Demi-elfe, Polyglotte : la langue apprise est maintenant demandée.'
      ),
      // 23/10
      (
        type: _a,
        texte:
            'Langues : liste du monde, langue de chaque race, langues apprises.'
      ),
      (
        type: _a,
        texte:
            'Compétences raciales : choix, jets avec difficulté, paliers et états.'
      ),
      (
        type: _a,
        texte:
            'Page dé : bandeau Réussite / Échec et provenance de chaque bonus.'
      ),
      (
        type: _a,
        texte:
            'Gnome : arme, instrument et porte-bonheur choisis à la création.'
      ),
      (
        type: _m,
        texte:
            'Données des races et des équipements mises à jour (effets détaillés).'
      ),
      (type: _c, texte: 'Gnome : écran rouge au rang 2 corrigé.'),
      // 22/10
      (
        type: _a,
        texte: 'Personnage actif et jets du personnage sur la page dé.'
      ),
      (
        type: _a,
        texte:
            'Page dé : modificateur libre, avantage et désavantage en couleur.'
      ),
      (
        type: _a,
        texte:
            'Inventaire : ajout depuis le catalogue, armes à une ou deux mains.'
      ),
      (
        type: _a,
        texte:
            'Fiche : dégâts selon l\'arme équipée, avec le détail de leur origine.'
      ),
      (
        type: _a,
        texte: 'Règle des deux mains à l\'équipement des armes et boucliers.'
      ),
      (type: _a, texte: 'Menu latéral qui peut rester ouvert sur grand écran.'),
      (
        type: _m,
        texte: 'Création sur grand écran : race et classe sur la même étape.'
      ),
      (type: _m, texte: 'Fiche réorganisée en colonnes, onglets agrandis.'),
      // 21/10
      (
        type: _a,
        texte:
            'Menu latéral, lancer de d20, pages Classes, Races, Équipements, Bestiaire.'
      ),
      (
        type: _a,
        texte:
            'Charte graphique « Taverne » : thèmes sombre et parchemin, Cinzel, logo.'
      ),
      (
        type: _a,
        texte:
            'Profils physique / lanceur / hybride et jauges de vie et de mana.'
      ),
      (
        type: _a,
        texte: 'Versions à emporter : web (zip), Windows et Android (APK).'
      ),
      // 20/10
      (type: _a, texte: 'Historique daté des modifications, avec filtres.'),
      (
        type: _a,
        texte:
            'Montée de niveau : jets de vie et de mana, compétences, récapitulatif.'
      ),
      (type: _a, texte: 'Règles particulières automatiques avec leur origine.'),
      (type: _a, texte: 'Export et import des personnages (fichier ou texte).'),
      (type: _a, texte: 'Initiative, toucher, esquives et CA calculés.'),
    ],
  ),
  (
    version: '0.1.0',
    date: '19/10/2026',
    changements: [
      (
        type: _a,
        texte:
            'Première version : création de personnage en étapes (race, classe, caractéristiques, compétences).'
      ),
      (
        type: _a,
        texte:
            'Fiche du personnage : PV / PM, repos, statistiques, compétences, notes, inventaire.'
      ),
      (type: _a, texte: 'Sauvegarde des personnages sur l\'appareil.'),
    ],
  ),
];
