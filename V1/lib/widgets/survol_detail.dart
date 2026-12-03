import 'dart:async';

import 'package:flutter/material.dart';

/// Détail affiché au survol de la souris (4/12/2026) : une bulle à côté de
/// [child], qui montre [detail] (la fiche complète d'une race, d'une
/// classe…). Sur téléphone, pas de survol : un bouton « Détails » ouvre la
/// même fiche ailleurs.
class SurvolDetail extends StatefulWidget {
  const SurvolDetail({
    super.key,
    required this.child,
    required this.detail,
    this.titre,
    this.largeur = 420,
  });

  final Widget child;
  final WidgetBuilder detail;
  final String? titre;
  final double largeur;

  /// Délai avant l'ouverture : passer la souris sans s'arrêter n'ouvre rien.
  static const Duration delai = Duration(milliseconds: 500);

  @override
  State<SurvolDetail> createState() => _SurvolDetailState();
}

class _SurvolDetailState extends State<SurvolDetail> {
  final _lien = LayerLink();
  final _bulle = OverlayPortalController();
  Timer? _attente;
  var _surCarte = false;
  var _surBulle = false;

  @override
  void dispose() {
    _attente?.cancel();
    super.dispose();
  }

  void _entrer() {
    _surCarte = true;
    _attente?.cancel();
    _attente = Timer(SurvolDetail.delai, () {
      if (mounted && _surCarte && !_bulle.isShowing) _bulle.show();
    });
  }

  void _sortir() {
    _surCarte = false;
    _attente?.cancel();
    // Laisse le temps de passer de la carte à la bulle.
    _attente = Timer(const Duration(milliseconds: 150), () {
      if (mounted && !_surCarte && !_surBulle && _bulle.isShowing) {
        _bulle.hide();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return CompositedTransformTarget(
      link: _lien,
      child: OverlayPortal(
        controller: _bulle,
        overlayChildBuilder: (context) {
          final ecran = MediaQuery.sizeOf(context);
          final boite = this.context.findRenderObject() as RenderBox?;
          final origine = boite?.localToGlobal(Offset.zero) ?? Offset.zero;
          final taille = boite?.size ?? Size.zero;
          final largeur = widget.largeur.clamp(200.0, ecran.width - 16);
          // À droite de la carte s'il y a la place, sinon à gauche, sinon
          // par-dessus.
          final droite = origine.dx + taille.width + largeur + 8 <= ecran.width;
          final gauche = origine.dx - largeur - 8 >= 0;
          final dx = droite
              ? taille.width + 8
              : gauche
                  ? -largeur - 8
                  : 0.0;
          final hauteur = ecran.height * 0.7;
          final dy = (ecran.height - hauteur - 8 - origine.dy)
              .clamp(8 - origine.dy, 0.0);
          return Positioned(
            width: largeur,
            height: hauteur,
            child: CompositedTransformFollower(
              link: _lien,
              offset: Offset(dx, dy),
              child: MouseRegion(
                onEnter: (_) => _surBulle = true,
                onExit: (_) {
                  _surBulle = false;
                  _sortir();
                },
                child: Material(
                  key: const Key('bulle-survol'),
                  elevation: 8,
                  borderRadius: BorderRadius.circular(12),
                  clipBehavior: Clip.antiAlias,
                  color: Theme.of(context).colorScheme.surfaceContainerHigh,
                  child: widget.detail(context),
                ),
              ),
            ),
          );
        },
        child: MouseRegion(
          onEnter: (_) => _entrer(),
          onExit: (_) => _sortir(),
          child: widget.child,
        ),
      ),
    );
  }
}
