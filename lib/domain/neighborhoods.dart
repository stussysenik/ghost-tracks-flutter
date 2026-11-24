import 'geo.dart';
import 'neighborhood.dart';

/// Demo neighborhoods — seeded so the picker is never empty. Each carries the
/// bbox its generated shapes are fitted into.
const List<Neighborhood> demoNeighborhoods = [
  Neighborhood(
    slug: 'prague-vinohrady',
    label: 'Vinohrady',
    icon: '🏛️',
    center: LngLat(14.437, 50.075),
    bbox: BoundingBox(14.418, 50.065, 14.456, 50.086),
    seedCity: 'Prague',
  ),
  Neighborhood(
    slug: 'prague-old-town',
    label: 'Old Town',
    icon: '🏰',
    center: LngLat(14.42, 50.087),
    bbox: BoundingBox(14.409, 50.08, 14.431, 50.094),
    seedCity: 'Prague',
  ),
  Neighborhood(
    slug: 'prague-vysehrad',
    label: 'Vyšehrad',
    icon: '🌳',
    center: LngLat(14.416, 50.063),
    bbox: BoundingBox(14.404, 50.057, 14.428, 50.07),
    seedCity: 'Prague',
  ),
];
