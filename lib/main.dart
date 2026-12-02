import 'package:flutter/material.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const DesignStudioApp());
}

class DesignStudioApp extends StatelessWidget {
  const DesignStudioApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Design Studio',
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF101114),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF9B8CFF),
          brightness: Brightness.dark,
          surface: const Color(0xFF191A20),
        ),
      ),
      home: const StudioHomePage(),
    );
  }
}

class StudioHomePage extends StatefulWidget {
  const StudioHomePage({super.key});

  @override
  State<StudioHomePage> createState() => _StudioHomePageState();
}

class _StudioHomePageState extends State<StudioHomePage> {
  final List<DesignLayer> _layers = [
    DesignLayer(id: 1, name: 'Headline', kind: LayerKind.text),
    DesignLayer(id: 2, name: 'Background shape', kind: LayerKind.shape),
  ];
  int _selectedId = 1;
  int _nextId = 3;
  int _historyCount = 0;

  DesignLayer? get _selectedLayer {
    for (final layer in _layers) {
      if (layer.id == _selectedId) return layer;
    }
    return null;
  }

  void _addLayer(LayerKind kind) {
    setState(() {
      final layer = DesignLayer(
        id: _nextId++,
        name: kind == LayerKind.text ? 'New text' : 'New shape',
        kind: kind,
      );
      _layers.insert(0, layer);
      _selectedId = layer.id;
      _historyCount++;
    });
  }

  void _deleteSelected() {
    if (_selectedLayer == null) return;
    setState(() {
      _layers.removeWhere((layer) => layer.id == _selectedId);
      _selectedId = _layers.isEmpty ? -1 : _layers.first.id;
      _historyCount++;
    });
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 850;
        return Scaffold(
          body: SafeArea(
            child: Column(
              children: [
                _TopBar(
                  onAddText: () => _addLayer(LayerKind.text),
                  onAddShape: () => _addLayer(LayerKind.shape),
                ),
                Expanded(
                  child: isWide
                      ? Row(
                          children: [
                            _ToolRail(
                              onAddText: () => _addLayer(LayerKind.text),
                              onAddShape: () => _addLayer(LayerKind.shape),
                            ),
                            Expanded(
                              child: _Workspace(
                                selectedLayer: _selectedLayer,
                                historyCount: _historyCount,
                                onDelete: _deleteSelected,
                              ),
                            ),
                            SizedBox(
                              width: 250,
                              child: _LayersPanel(
                                layers: _layers,
                                selectedId: _selectedId,
                                onSelect: (id) =>
                                    setState(() => _selectedId = id),
                              ),
                            ),
                          ],
                        )
                      : Column(
                          children: [
                            Expanded(
                              child: _Workspace(
                                selectedLayer: _selectedLayer,
                                historyCount: _historyCount,
                                onDelete: _deleteSelected,
                              ),
                            ),
                            SizedBox(
                              height: 190,
                              child: _LayersPanel(
                                layers: _layers,
                                selectedId: _selectedId,
                                onSelect: (id) =>
                                    setState(() => _selectedId = id),
                              ),
                            ),
                            _MobileTools(
                              onAddText: () => _addLayer(LayerKind.text),
                              onAddShape: () => _addLayer(LayerKind.shape),
                              onDelete: _deleteSelected,
                            ),
                          ],
                        ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.onAddText, required this.onAddShape});
  final VoidCallback onAddText;
  final VoidCallback onAddShape;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 62,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: const BoxDecoration(
        color: Color(0xFF191A20),
        border: Border(bottom: BorderSide(color: Color(0xFF292A32))),
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: const Color(0xFF9B8CFF).withValues(alpha: .16),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.auto_awesome, color: Color(0xFFB8AEFF)),
          ),
          const SizedBox(width: 10),
          const Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('DESIGN STUDIO',
                  style: TextStyle(
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.2,
                      fontSize: 12)),
              Text('Untitled project',
                  style: TextStyle(color: Colors.white54, fontSize: 11)),
            ],
          ),
          const Spacer(),
          IconButton(
              tooltip: 'Add text', onPressed: onAddText, icon: const Icon(Icons.title)),
          IconButton(
              tooltip: 'Add shape',
              onPressed: onAddShape,
              icon: const Icon(Icons.crop_square)),
          const SizedBox(width: 4),
          FilledButton.tonalIcon(
            onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                  content: Text('Export workflow is planned for a later build.')),
            ),
            icon: const Icon(Icons.ios_share, size: 17),
            label: const Text('Export'),
          ),
        ],
      ),
    );
  }
}

class _ToolRail extends StatelessWidget {
  const _ToolRail({required this.onAddText, required this.onAddShape});
  final VoidCallback onAddText;
  final VoidCallback onAddShape;

  @override
  Widget build(BuildContext context) => Container(
        width: 68,
        decoration: const BoxDecoration(
          color: Color(0xFF191A20),
          border: Border(right: BorderSide(color: Color(0xFF292A32))),
        ),
        child: Column(
          children: [
            const SizedBox(height: 12),
            _RailButton(
                icon: Icons.near_me_outlined,
                label: 'Select',
                selected: true,
                onTap: () {}),
            _RailButton(icon: Icons.title, label: 'Text', onTap: onAddText),
            _RailButton(
                icon: Icons.shapes_outlined,
                label: 'Shapes',
                onTap: onAddShape),
            _RailButton(
                icon: Icons.image_outlined, label: 'Images', onTap: () {}),
            _RailButton(
                icon: Icons.palette_outlined, label: 'Colors', onTap: () {}),
          ],
        ),
      );
}

class _RailButton extends StatelessWidget {
  const _RailButton(
      {required this.icon,
      required this.label,
      required this.onTap,
      this.selected = false});
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Container(
            width: 54,
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: BoxDecoration(
              color: selected
                  ? const Color(0xFF9B8CFF).withValues(alpha: .15)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              children: [
                Icon(icon,
                    color: selected
                        ? const Color(0xFFB8AEFF)
                        : Colors.white70,
                    size: 21),
                const SizedBox(height: 5),
                Text(label,
                    style: TextStyle(
                        fontSize: 9,
                        color: selected
                            ? const Color(0xFFB8AEFF)
                            : Colors.white54)),
              ],
            ),
          ),
        ),
      );
}

class _Workspace extends StatelessWidget {
  const _Workspace(
      {required this.selectedLayer,
      required this.onDelete,
      required this.historyCount});
  final DesignLayer? selectedLayer;
  final VoidCallback onDelete;
  final int historyCount;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFF101114),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
            child: Row(
              children: [
                const Text('CANVAS',
                    style: TextStyle(
                        fontSize: 10,
                        letterSpacing: 1.4,
                        color: Colors.white54,
                        fontWeight: FontWeight.bold)),
                const Spacer(),
                const Text('1080 × 1080 px',
                    style: TextStyle(fontSize: 11, color: Colors.white38)),
                const SizedBox(width: 12),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  tooltip: 'Delete selected layer',
                  onPressed: selectedLayer == null ? null : onDelete,
                  icon: const Icon(Icons.delete_outline, size: 18),
                ),
              ],
            ),
          ),
          Expanded(
            child: Center(
              child: AspectRatio(
                aspectRatio: 1,
                child: Container(
                  margin: const EdgeInsets.all(16),
                  clipBehavior: Clip.hardEdge,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF4F0E8),
                    borderRadius: BorderRadius.circular(3),
                    boxShadow: const [
                      BoxShadow(
                          color: Colors.black54,
                          blurRadius: 35,
                          offset: Offset(0, 18))
                    ],
                  ),
                  child: Stack(
                    children: [
                      Positioned(
                        right: -45,
                        top: -50,
                        child: Container(
                          width: 210,
                          height: 210,
                          decoration: const BoxDecoration(
                              color: Color(0xFFFFC857), shape: BoxShape.circle),
                        ),
                      ),
                      const Positioned(
                        left: 28,
                        top: 30,
                        child: SizedBox(
                          width: 44,
                          height: 5,
                          child: ColoredBox(color: Color(0xFF262626)),
                        ),
                      ),
                      Positioned(
                        left: 28,
                        right: 28,
                        bottom: 42,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              selectedLayer?.kind == LayerKind.text
                                  ? 'MAKE\nIT MATTER.'
                                  : 'YOUR NEXT\nBIG IDEA.',
                              style: const TextStyle(
                                color: Color(0xFF202020),
                                fontSize: 42,
                                height: .98,
                                fontWeight: FontWeight.w900,
                                letterSpacing: -2.4,
                              ),
                            ),
                            const SizedBox(height: 14),
                            Container(
                                width: 42,
                                height: 4,
                                color: const Color(0xFFEA5B42)),
                            const SizedBox(height: 10),
                            const Text('A canvas for ideas without limits.',
                                style: TextStyle(
                                    color: Color(0xFF55514B), fontSize: 11)),
                          ],
                        ),
                      ),
                      Positioned(
                        right: 24,
                        bottom: 24,
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            border: Border.all(
                                color: const Color(0xFF242424), width: 1.5),
                            borderRadius: BorderRadius.circular(3),
                          ),
                          child: const Icon(Icons.north_east,
                              color: Color(0xFF242424), size: 18),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 0, 18, 12),
            child: Row(
              children: [
                Text('Selected: \${selectedLayer?.name ?? 'None'}',
                    style: const TextStyle(
                        color: Colors.white54, fontSize: 11)),
                const Spacer(),
                Text('History $historyCount',
                    style:
                        const TextStyle(color: Colors.white38, fontSize: 11)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LayersPanel extends StatelessWidget {
  const _LayersPanel(
      {required this.layers,
      required this.selectedId,
      required this.onSelect});
  final List<DesignLayer> layers;
  final int selectedId;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Color(0xFF191A20),
        border: Border(left: BorderSide(color: Color(0xFF292A32))),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 14, 16, 10),
            child: Row(
              children: [
                Icon(Icons.layers_outlined, size: 16, color: Colors.white70),
                SizedBox(width: 8),
                Text('LAYERS',
                    style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.3)),
              ],
            ),
          ),
          const Divider(height: 1, color: Color(0xFF292A32)),
          Expanded(
            child: layers.isEmpty
                ? const Center(
                    child: Text('No layers yet',
                        style: TextStyle(color: Colors.white38, fontSize: 12)))
                : ListView.builder(
                    itemCount: layers.length,
                    itemBuilder: (context, index) {
                      final layer = layers[index];
                      final selected = layer.id == selectedId;
                      return ListTile(
                        dense: true,
                        selected: selected,
                        selectedTileColor:
                            const Color(0xFF9B8CFF).withValues(alpha: .12),
                        leading: Icon(
                            layer.kind == LayerKind.text
                                ? Icons.title
                                : Icons.crop_square,
                            size: 18,
                            color: selected
                                ? const Color(0xFFB8AEFF)
                                : Colors.white54),
                        title: Text(layer.name,
                            style: TextStyle(
                                fontSize: 12,
                                color: selected ? Colors.white : Colors.white70)),
                        trailing: const Icon(Icons.visibility_outlined,
                            size: 16, color: Colors.white38),
                        onTap: () => onSelect(layer.id),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _MobileTools extends StatelessWidget {
  const _MobileTools(
      {required this.onAddText,
      required this.onAddShape,
      required this.onDelete});
  final VoidCallback onAddText;
  final VoidCallback onAddShape;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: const BoxDecoration(
          color: Color(0xFF191A20),
          border: Border(top: BorderSide(color: Color(0xFF292A32))),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            _MobileTool(icon: Icons.title, label: 'Text', onTap: onAddText),
            _MobileTool(
                icon: Icons.crop_square, label: 'Shape', onTap: onAddShape),
            _MobileTool(
                icon: Icons.delete_outline, label: 'Delete', onTap: onDelete),
            const _MobileTool(icon: Icons.tune, label: 'Edit', onTap: null),
            const _MobileTool(
                icon: Icons.image_outlined, label: 'Image', onTap: null),
          ],
        ),
      );
}

class _MobileTool extends StatelessWidget {
  const _MobileTool(
      {required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon,
                  size: 20,
                  color: onTap == null ? Colors.white30 : Colors.white70),
              const SizedBox(height: 3),
              Text(label,
                  style:
                      const TextStyle(fontSize: 9, color: Colors.white54)),
            ],
          ),
        ),
      );
}

enum LayerKind { text, shape }

class DesignLayer {
  const DesignLayer(
      {required this.id, required this.name, required this.kind});
  final int id;
  final String name;
  final LayerKind kind;
}
