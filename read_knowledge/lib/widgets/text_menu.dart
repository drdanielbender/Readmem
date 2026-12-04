import 'package:flutter/material.dart';

/// Kontextmenü eines Textfelds ohne „Text scannen“ (iOS Live Text), das sonst
/// in leeren Feldern die Kamera anbietet. Alles andere bleibt wie üblich.
Widget menuWithoutScanText(BuildContext context, EditableTextState state) {
  if (SystemContextMenu.isSupportedByField(state)) {
    return SystemContextMenu.editableText(
      editableTextState: state,
      items: [
        for (final item in SystemContextMenu.getDefaultItems(state))
          if (item is! IOSSystemContextMenuItemLiveText) item,
      ],
    );
  }
  return AdaptiveTextSelectionToolbar.buttonItems(
    anchors: state.contextMenuAnchors,
    buttonItems: [
      for (final item in state.contextMenuButtonItems)
        if (item.type != ContextMenuButtonType.liveTextInput) item,
    ],
  );
}
