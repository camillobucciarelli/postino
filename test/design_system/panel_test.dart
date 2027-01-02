// The goldens of the panel of the compositore (#425): its bar when reduced, and its surface with the commands.
import 'package:postino/design_system/design_system.dart';

import '../support/golden_grid.dart';

void main() => testComponentGoldens({
  'panel_bar': () => PostinoPanelBar(
    title: 'Cena di sabato con Ada, Bruno e Carla',
    actions: [
      PostinoIconButton(icon: PostinoIcons.chevronUp, label: 'Ripristina', onPressed: () {}),
      PostinoIconButton(icon: PostinoIcons.enlarge, label: 'Ingrandisci', onPressed: () {}),
      PostinoIconButton(icon: PostinoIcons.close, label: 'Chiudi', onPressed: () {}),
    ],
  ),
  'panel_surface': () => PostinoPanelSurface(
    child: PostinoAppBar(
      title: 'Nuovo messaggio',
      actions: [
        PostinoIconButton(icon: PostinoIcons.reduce, label: 'Riduci', onPressed: () {}),
        PostinoIconButton(icon: PostinoIcons.shrink, label: 'Ripristina', onPressed: () {}),
        PostinoIconButton(icon: PostinoIcons.close, label: 'Chiudi', onPressed: () {}),
      ],
    ),
  ),
});
