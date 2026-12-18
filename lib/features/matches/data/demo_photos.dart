/// Photos for demo mode, bundled in assets/demo/. Served by
/// DemoPhotoStorage ("asset:" URLs load with AssetImage). Everyone else in the
/// demo shows their aura portrait.
const demoPhotos = <String, List<String>>{
  'm5': ['asset:assets/demo/karan.jpg'], // Karan
  'm4': ['asset:assets/demo/aditya.jpg'], // Aditya
  'p1': ['asset:assets/demo/priya.jpg'], // Ananya (seen by demo users who like women)
};

/// The demo account's own photo (Asha).
const demoShowcasePhoto = 'asset:assets/demo/asha.jpg';

List<String> demoPhotosFor(String id) => demoPhotos[id] ?? const [];

String? demoPhotoFor(String id) {
  final list = demoPhotos[id];
  return list == null || list.isEmpty ? null : list.first;
}
