# SimulTrans interface

SimulTrans follows Apple's Liquid Glass design language: a light window backdrop, a few glass tiles in the style of Control Center, capsule controls, and one prominent action. Blue is the primary action, green marks something that is on or live, red is reserved for stopping and errors.

`SimulTransTheme.swift` owns the palette and every shared component. Existing localized text and application state remain the source of UI content.

## Tiles

- `STWindowBackdrop` fills a window. Windows keep the default opaque window background; the blur comes from the backdrop view.
- `STTile` is the surface behind each group: 20-point continuous corners, 10-point gaps between tiles, `STTheme.windowInset` (12 points) from the window edge. On macOS 26 and later it is system Liquid Glass (`glassEffect`); earlier systems get a flat translucent fill.
- `STTileIcon` is a 36-point round icon. It is filled with colour when the tile's setting is on.
- A tile title is 13-point semibold, its detail line 11-point. Text is never smaller than 11 points.
- Controls inside a tile are not glass: glass is not stacked on glass.

## Controls

- `STCapsulePicker`: a capsule track with a white thumb, for a choice among a few options.
- `STCapsuleMenu`: a capsule that opens a menu, for a choice among many.
- `STBarSlider`: a thick capsule slider. The icon sits inside the thumb end and the value is shown beside the bar. It is continuous, with no steps.
- `STButtonStyle`: capsule buttons. `primary` and `destructive` are tinted glass, `secondary` is clear glass, `quiet` only shows a fill on hover.
- `STBrandMark`: the logo and wordmark, used in the popover and onboarding.

## Windows

- Control window: fixed 336-point width, not resizable; its height follows the tiles shown, and the app delegate animates the window with the same curve as the tiles. It has an empty unified toolbar so the title bar is 52 points tall, and `ControlWindowView` draws its header (session status, transcript menu, settings button) in that row, level with the window buttons and ending on the tiles' right edge. The live caption tile reserves its lines so the height does not change while captions come and go.
- Settings: a capsule tab picker on top, then one tile per setting with its control on the right.
- Menu bar popover and onboarding: the same tiles and capsule buttons.
- Caption overlay: stays dark with high-contrast white text for use over video. Opacity affects its background, not the text.

## Motion

`STMotion.swift` owns every curve and turns them all off with Reduce Motion. Motion answers an action, new text or real sound; nothing loops on its own, so an idle window costs no drawing.

- Starting a session grows the language tile into the live caption; the other tiles and the window follow.
- `STStreamingText` fades in only the words that arrived. Live text is not selectable; finished captions are.
- A new caption pushes older ones up. A finished caption stays in place and only loses its tint.
- `STLevelBars` shows the loudness of the captured audio. Flat dots while running mean no sound is reaching the app.
- Pickers slide one thumb between options. The overlay window fades in and out.

## Interaction and accessibility

Buttons give pressed feedback and respect Reduce Motion; the backdrop respects Reduce Transparency. Icon-only buttons carry accessibility labels. Preserve native keyboard operation, permission prompts, destructive-action confirmation, caption text selection and the overlay's manual scroll/follow behaviour.

## Checking a layout

```
SimulTrans --snapshot out.png [--view control|settings|popover|overlay|onboarding]
           [--tab general|recognition|languages|overlay|advanced] [--dark] [--live] [--probe] [--sequence]
```

This renders one window to a PNG without showing it and exits. `--live` fills in a sample running session; `--probe` prints the title bar height and which view receives a click on the settings button. `--sequence` treats the path as a folder and writes frames of the control or overlay transitions. Liquid Glass cannot be captured this way, so snapshots draw the flat fallback surfaces: they verify layout, not the glass itself.
