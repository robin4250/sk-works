import 'package:flutter/material.dart';
import '../international/language_controller.dart';
import 'sko_theme.dart';

class ThemeColorSettings133 extends StatelessWidget {
  const ThemeColorSettings133({super.key});

  Future<void> _choose(BuildContext context, Color initial) async {
    final color = await showDialog<Color>(
      context: context,
      builder: (_) => _CustomColorDialog133(initial: initial),
    );
    if (color == null || !context.mounted) return;
    try {
      await SkoThemeController.setCustomColor(color);
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(SkoLanguageController.tr('カラーを保存できませんでした。'))),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<SkoPalette>(
    valueListenable: SkoThemeController.palette,
    builder: (context, palette, _) => Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    SkoLanguageController.tr('テーマカラー'),
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                ),
                Semantics(
                  label:
                      '${SkoLanguageController.tr('現在のカラー')} ${_hex(palette.brand)}',
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 20,
                        height: 20,
                        decoration: BoxDecoration(
                          color: palette.brand,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: Theme.of(context).colorScheme.outline,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(_hex(palette.brand)),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                ChoiceChip(
                  label: Text(SkoLanguageController.tr('SKOカラー')),
                  selected: palette.key == 'sko_blue',
                  onSelected: (_) async {
                    try {
                      await SkoThemeController.setPalette('sko_blue');
                    } catch (_) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              SkoLanguageController.tr('カラーを保存できませんでした。'),
                            ),
                          ),
                        );
                      }
                    }
                  },
                ),
                ActionChip(
                  label: Text(SkoLanguageController.tr('他の色を選ぶ')),
                  avatar: const Icon(Icons.palette_outlined),
                  onPressed: () => _choose(context, palette.brand),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}

String _hex(Color color) =>
    '#${(color.toARGB32() & 0xffffff).toRadixString(16).padLeft(6, '0').toUpperCase()}';

class _CustomColorDialog133 extends StatefulWidget {
  const _CustomColorDialog133({required this.initial});
  final Color initial;
  @override
  State<_CustomColorDialog133> createState() => _CustomColorDialog133State();
}

class _CustomColorDialog133State extends State<_CustomColorDialog133> {
  late HSVColor _hsv = HSVColor.fromColor(widget.initial);
  late final TextEditingController _hexController = TextEditingController(
    text: _hex(widget.initial),
  );
  final _form = GlobalKey<FormState>();
  @override
  void dispose() {
    _hexController.dispose();
    super.dispose();
  }

  void _update(HSVColor hsv) => setState(() {
    _hsv = hsv;
    _hexController.text = _hex(hsv.toColor());
    _form.currentState?.validate();
  });

  Color? _parse(String text) {
    final value = text.trim().replaceFirst(RegExp(r'^#'), '');
    return RegExp(r'^[0-9a-fA-F]{6}$').hasMatch(value)
        ? Color(0xff000000 | int.parse(value, radix: 16))
        : null;
  }

  Widget _slider(
    String label,
    double value,
    double max,
    ValueChanged<double> onChanged,
  ) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(SkoLanguageController.tr(label)),
      Slider(
        semanticFormatterCallback: (v) => '${(v / max * 100).round()}%',
        value: value,
        max: max,
        onChanged: onChanged,
      ),
    ],
  );

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(SkoLanguageController.tr('他の色を選ぶ')),
    content: SizedBox(
      width: 380,
      child: SingleChildScrollView(
        child: Form(
          key: _form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: _hsv.toColor(),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  SkoLanguageController.tr('カラーのプレビュー'),
                  textAlign: TextAlign.center,
                  style: TextStyle(color: SkoTheme.onBrand(_hsv.toColor())),
                ),
              ),
              const SizedBox(height: 12),
              _slider('色合い', _hsv.hue, 360, (v) => _update(_hsv.withHue(v))),
              _slider(
                '鮮やかさ',
                _hsv.saturation,
                1,
                (v) => _update(_hsv.withSaturation(v)),
              ),
              _slider('明るさ', _hsv.value, 1, (v) => _update(_hsv.withValue(v))),
              TextFormField(
                controller: _hexController,
                autocorrect: false,
                enableSuggestions: false,
                decoration: InputDecoration(
                  labelText: SkoLanguageController.tr('カラーコード（#RRGGBB）'),
                ),
                validator: (v) => _parse(v ?? '') == null
                    ? SkoLanguageController.tr('6桁のカラーコードを入力してください。')
                    : null,
                onChanged: (v) {
                  final color = _parse(v);
                  if (color != null) {
                    setState(() => _hsv = HSVColor.fromColor(color));
                  }
                },
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  for (final palette in SkoTheme.palettes)
                    ActionChip(
                      label: Text(SkoLanguageController.tr(palette.label)),
                      avatar: CircleAvatar(
                        radius: 8,
                        backgroundColor: palette.brand,
                      ),
                      onPressed: () =>
                          _update(HSVColor.fromColor(palette.brand)),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: Text(SkoLanguageController.tr('キャンセル')),
      ),
      FilledButton(
        onPressed: () {
          if (_form.currentState!.validate()) {
            Navigator.pop(context, _parse(_hexController.text));
          }
        },
        child: Text(SkoLanguageController.tr('この色にする')),
      ),
    ],
  );
}
