# Synchronisation pendant une séance — analyse (3/12/2026, version 0.88.0)

Ce qui passe d'un appareil à l'autre pendant une séance, avec quel délai,
et ce qui peut ne pas arriver (ou arriver en retard).

## 1. Ce qui est instantané (moins d'une seconde)

L'application « écoute » ces données en continu : un changement arrive tout
seul chez tous, sans rien faire.

- Mode (combat / exploration), tour, manche, ordre, embuscade.
- Créatures (ajout, PV, carte cachée, nom caché), bonus et malus du MJ.
- Jets de dés et logs, fenêtre de réaction, dégâts reçus, esquives.
- Messages, butins, objets envoyés, pions des cartes, liste des membres.
- Paramètres de la campagne (permissions).

## 2. Ce qui arrive avec un délai voulu

Ces envois sont espacés exprès, pour limiter les écritures (offre gratuite
de Firebase).

| Donnée | Délai | Pourquoi |
|---|---|---|
| PV / PM / PE publiés par un joueur | 2 s en combat, 15 s en exploration | Regroupe les changements rapides |
| Fiche modifiée par le MJ | 3 s ; la version du MJ prime pendant 20 s | Le joueur reçoit, puis republie |
| Fiche complète d'un joueur (équipement, inventaire…) | Jusqu'à 10 s (envois regroupés) | Sauvegarde automatique forcée en séance (0.87) |
| Présence (« absent ») | Jusqu'à 3 à 4 min | Signal toutes les 3 min |

## 3. Ce qui peut ne pas se synchroniser (points faibles)

1. **Fiches entre PJ.** La fiche d'un PJ ne part en ligne que depuis
   l'appareil de son propriétaire. Application fermée, téléphone en veille
   ou hors réseau : les autres voient une fiche ancienne. *Pas de solution
   simple tant que la fiche n'est enregistrée que par son propriétaire.*
2. **Téléphone en veille / onglet en arrière-plan (surtout iPhone).**
   Safari met en pause l'application : plus rien n'arrive ni ne part. Au
   retour, tout se remet à jour, mais une fenêtre de réaction a pu être
   manquée. *Garder l'écran allumé pendant la séance.*
3. **Hors réseau.** Les jets et les modifications restent sur l'appareil
   et partent au retour du réseau, donc en retard pour les autres.
4. **Notes de séances.** Elles ne s'affichent pas en continu (chargées à
   l'ouverture). *0.88.0 : bouton « Recharger », et à l'enregistrement les
   lignes ajoutées entre-temps (par le MJ ou un autre PJ) sont gardées ; si
   le texte a été réécrit, l'application demande avant de remplacer.*
5. **Lignes ajoutées automatiquement aux notes** (critiques, début de
   combat…). Deux lignes arrivées ensemble pouvaient s'écraser. *Corrigé en
   0.88.0 (notées l'une après l'autre).*
6. **Retour du MJ dans une séance en combat.** L'ordre était recalculé avant
   l'arrivée des créatures : l'embuscade et l'ordre étaient perdus. *Corrigé
   en 0.88.0.*
7. **Deux changements très rapprochés sur la même chose** (à surveiller) :
   - deux permissions cochées très vite l'une après l'autre : la seconde
     peut partir avec l'ancienne version des paramètres et annuler la
     première (il suffit de recocher) ;
   - fiche d'une créature modifiée par le MJ pendant qu'un PJ la blesse :
     la dernière écriture gagne (les PV peuvent revenir en arrière).
8. **Appareils sur des versions différentes.** Un appareil ancien ne connaît
   pas les nouvelles informations (exemple : cibles des jets avant la 0.86).
   *Tout le monde doit avoir la même version.*

## 4. Pistes si un problème revient

- Points 7 : écrire seulement le champ modifié (au lieu de tout l'objet).
- Point 4 : notes affichées en continu, comme les jets.
- Point 1 : copie de la fiche publiée en séance (comme les PV), lisible par
  les autres PJ même quand l'appareil du propriétaire est fermé.
