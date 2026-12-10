import 'package:flutter/material.dart';
import '../core/constants/app_assets.dart';

/// Local demo size charts for the Size Guide (reference 19.png).
/// Every length is stored in **centimetres**; [SizeChart.format] converts
/// to inches (÷ 2.54) on demand. Shoe sizes (UK / US / EU) never convert.

enum ChartKind { tops, bottoms, footwear }

class ChartColumn {
  final String label;

  /// false for labels such as UK / US / EU shoe sizes.
  final bool convertible;
  const ChartColumn(this.label, {this.convertible = true});
}

/// One chart row: a size label plus one cell per column. A cell holds one
/// value or a `[min, max]` range.
class SizeRow {
  final String size;
  final List<List<num>> cells;
  const SizeRow(this.size, this.cells);
}

class SizeChart {
  final String title;
  final ChartKind kind;
  final List<ChartColumn> columns;
  final List<SizeRow> rows;
  const SizeChart(this.title, this.kind, this.columns, this.rows);

  /// Formats a cell, converting cm → inch when [inch] and the column allows.
  static String format(List<num> cell, ChartColumn col, {required bool inch}) {
    String one(num v) {
      if (!col.convertible) return _trim(v.toDouble());
      if (!inch) return _trim(v.toDouble());
      return _trim((v / 2.54 * 10).round() / 10);
    }

    return cell.length == 2
        ? '${one(cell[0])} - ${one(cell[1])}'
        : one(cell[0]);
  }

  static String _trim(double v) =>
      v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(1);
}

/// A "How to Measure" step.
class MeasureStep {
  final String title;
  final String body;
  final String? image;
  final IconData icon;
  const MeasureStep(this.title, this.body, {this.image, required this.icon});
}

const kSizeGuideGenders = ['Men', 'Women', 'Kids', 'Footwear'];

/// Category chips per gender tab, with their icons.
const Map<String, List<(String, IconData)>> kSizeGuideCategories = {
  'Men': _apparel,
  'Women': _apparel,
  'Kids': _apparel,
  'Footwear': [
    ('Men', Icons.ice_skating_outlined),
    ('Women', Icons.ice_skating_outlined),
    ('Kids', Icons.ice_skating_outlined),
  ],
};

const List<(String, IconData)> _apparel = [
  ('T-Shirts', Icons.checkroom_rounded),
  ('Shirts', Icons.dry_cleaning_outlined),
  ('Jeans', Icons.straighten_rounded),
  ('Joggers', Icons.directions_run_rounded),
  ('Shorts', Icons.crop_square_rounded),
  ('Jackets', Icons.layers_outlined),
];

const _tops = [
  ChartColumn('Chest'),
  ChartColumn('Length'),
  ChartColumn('Shoulder'),
  ChartColumn('Sleeve'),
];
const _bottoms = [
  ChartColumn('Waist'),
  ChartColumn('Hip'),
  ChartColumn('Inseam'),
  ChartColumn('Length'),
];
const _shoes = [
  ChartColumn('UK', convertible: false),
  ChartColumn('US', convertible: false),
  ChartColumn('EU', convertible: false),
  ChartColumn('Foot Length'),
];

SizeRow _row(String s, List<List<num>> c) => SizeRow(s, c);

/// gender → category → chart.
final Map<String, Map<String, SizeChart>> kSizeCharts = {
  'Men': {
    'T-Shirts': SizeChart('T-Shirt Size Chart', ChartKind.tops, _tops, [
      _row('S', [
        [92, 96],
        [66],
        [42],
        [20],
      ]),
      _row('M', [
        [96, 100],
        [68],
        [44],
        [21],
      ]),
      _row('L', [
        [100, 104],
        [70],
        [46],
        [22],
      ]),
      _row('XL', [
        [104, 108],
        [72],
        [48],
        [23],
      ]),
      _row('XXL', [
        [108, 112],
        [74],
        [50],
        [24],
      ]),
    ]),
    'Shirts': SizeChart('Shirt Size Chart', ChartKind.tops, _tops, [
      _row('S', [
        [96, 100],
        [72],
        [44],
        [62],
      ]),
      _row('M', [
        [100, 104],
        [74],
        [45],
        [63],
      ]),
      _row('L', [
        [104, 108],
        [76],
        [46],
        [64],
      ]),
      _row('XL', [
        [108, 112],
        [78],
        [48],
        [65],
      ]),
      _row('XXL', [
        [112, 116],
        [80],
        [50],
        [66],
      ]),
    ]),
    'Jeans': SizeChart('Jeans Size Chart', ChartKind.bottoms, _bottoms, [
      _row('28', [
        [71],
        [89],
        [76],
        [100],
      ]),
      _row('30', [
        [76],
        [94],
        [78],
        [102],
      ]),
      _row('32', [
        [81],
        [99],
        [79],
        [104],
      ]),
      _row('34', [
        [86],
        [104],
        [80],
        [105],
      ]),
      _row('36', [
        [91],
        [109],
        [81],
        [106],
      ]),
      _row('38', [
        [97],
        [114],
        [81],
        [107],
      ]),
    ]),
    'Joggers': SizeChart('Jogger Size Chart', ChartKind.bottoms, _bottoms, [
      _row('S', [
        [71, 76],
        [94],
        [72],
        [98],
      ]),
      _row('M', [
        [76, 81],
        [99],
        [74],
        [100],
      ]),
      _row('L', [
        [81, 86],
        [104],
        [76],
        [102],
      ]),
      _row('XL', [
        [86, 91],
        [109],
        [77],
        [104],
      ]),
      _row('XXL', [
        [91, 97],
        [114],
        [78],
        [106],
      ]),
    ]),
    'Shorts': SizeChart('Shorts Size Chart', ChartKind.bottoms, _bottoms, [
      _row('S', [
        [71, 76],
        [94],
        [18],
        [46],
      ]),
      _row('M', [
        [76, 81],
        [99],
        [19],
        [47],
      ]),
      _row('L', [
        [81, 86],
        [104],
        [19],
        [48],
      ]),
      _row('XL', [
        [86, 91],
        [109],
        [20],
        [49],
      ]),
      _row('XXL', [
        [91, 97],
        [114],
        [20],
        [50],
      ]),
    ]),
    'Jackets': SizeChart('Jacket Size Chart', ChartKind.tops, _tops, [
      _row('S', [
        [100, 104],
        [66],
        [45],
        [63],
      ]),
      _row('M', [
        [104, 108],
        [68],
        [46],
        [64],
      ]),
      _row('L', [
        [108, 112],
        [70],
        [48],
        [65],
      ]),
      _row('XL', [
        [112, 116],
        [72],
        [50],
        [66],
      ]),
      _row('XXL', [
        [116, 120],
        [74],
        [52],
        [67],
      ]),
    ]),
  },
  'Women': {
    'T-Shirts': SizeChart('T-Shirt Size Chart', ChartKind.tops, _tops, [
      _row('XS', [
        [80, 84],
        [58],
        [36],
        [16],
      ]),
      _row('S', [
        [84, 88],
        [60],
        [37],
        [17],
      ]),
      _row('M', [
        [88, 92],
        [62],
        [38],
        [17],
      ]),
      _row('L', [
        [92, 96],
        [64],
        [39],
        [18],
      ]),
      _row('XL', [
        [96, 100],
        [66],
        [40],
        [19],
      ]),
    ]),
    'Shirts': SizeChart('Shirt Size Chart', ChartKind.tops, _tops, [
      _row('XS', [
        [84, 88],
        [64],
        [36],
        [58],
      ]),
      _row('S', [
        [88, 92],
        [65],
        [37],
        [58],
      ]),
      _row('M', [
        [92, 96],
        [66],
        [38],
        [59],
      ]),
      _row('L', [
        [96, 100],
        [67],
        [39],
        [60],
      ]),
      _row('XL', [
        [100, 104],
        [68],
        [40],
        [60],
      ]),
    ]),
    'Jeans': SizeChart('Jeans Size Chart', ChartKind.bottoms, _bottoms, [
      _row('26', [
        [66],
        [91],
        [74],
        [98],
      ]),
      _row('28', [
        [71],
        [96],
        [75],
        [99],
      ]),
      _row('30', [
        [76],
        [101],
        [76],
        [100],
      ]),
      _row('32', [
        [81],
        [106],
        [76],
        [101],
      ]),
      _row('34', [
        [86],
        [111],
        [77],
        [102],
      ]),
    ]),
    'Joggers': SizeChart('Jogger Size Chart', ChartKind.bottoms, _bottoms, [
      _row('XS', [
        [61, 66],
        [86],
        [70],
        [94],
      ]),
      _row('S', [
        [66, 71],
        [91],
        [71],
        [95],
      ]),
      _row('M', [
        [71, 76],
        [96],
        [72],
        [96],
      ]),
      _row('L', [
        [76, 81],
        [101],
        [73],
        [97],
      ]),
      _row('XL', [
        [81, 86],
        [106],
        [74],
        [98],
      ]),
    ]),
    'Shorts': SizeChart('Shorts Size Chart', ChartKind.bottoms, _bottoms, [
      _row('XS', [
        [61, 66],
        [86],
        [10],
        [30],
      ]),
      _row('S', [
        [66, 71],
        [91],
        [10],
        [31],
      ]),
      _row('M', [
        [71, 76],
        [96],
        [11],
        [32],
      ]),
      _row('L', [
        [76, 81],
        [101],
        [11],
        [33],
      ]),
      _row('XL', [
        [81, 86],
        [106],
        [12],
        [34],
      ]),
    ]),
    'Jackets': SizeChart('Jacket Size Chart', ChartKind.tops, _tops, [
      _row('XS', [
        [86, 90],
        [56],
        [37],
        [58],
      ]),
      _row('S', [
        [90, 94],
        [57],
        [38],
        [59],
      ]),
      _row('M', [
        [94, 98],
        [58],
        [39],
        [60],
      ]),
      _row('L', [
        [98, 102],
        [59],
        [40],
        [61],
      ]),
      _row('XL', [
        [102, 106],
        [60],
        [41],
        [62],
      ]),
    ]),
  },
  'Kids': {
    'T-Shirts': SizeChart('T-Shirt Size Chart', ChartKind.tops, _tops, [
      _row('2-3Y', [
        [54],
        [38],
        [25],
        [11],
      ]),
      _row('4-5Y', [
        [58],
        [42],
        [27],
        [12],
      ]),
      _row('6-7Y', [
        [64],
        [46],
        [29],
        [13],
      ]),
      _row('8-9Y', [
        [70],
        [50],
        [31],
        [14],
      ]),
      _row('10-11Y', [
        [76],
        [54],
        [33],
        [15],
      ]),
      _row('12-13Y', [
        [82],
        [58],
        [35],
        [16],
      ]),
    ]),
    'Shirts': SizeChart('Shirt Size Chart', ChartKind.tops, _tops, [
      _row('2-3Y', [
        [56],
        [40],
        [26],
        [30],
      ]),
      _row('4-5Y', [
        [60],
        [44],
        [28],
        [34],
      ]),
      _row('6-7Y', [
        [66],
        [48],
        [30],
        [38],
      ]),
      _row('8-9Y', [
        [72],
        [52],
        [32],
        [42],
      ]),
      _row('10-11Y', [
        [78],
        [56],
        [34],
        [46],
      ]),
      _row('12-13Y', [
        [84],
        [60],
        [36],
        [50],
      ]),
    ]),
    'Jeans': SizeChart('Jeans Size Chart', ChartKind.bottoms, _bottoms, [
      _row('2-3Y', [
        [50],
        [56],
        [36],
        [52],
      ]),
      _row('4-5Y', [
        [53],
        [60],
        [43],
        [60],
      ]),
      _row('6-7Y', [
        [56],
        [65],
        [50],
        [68],
      ]),
      _row('8-9Y', [
        [59],
        [70],
        [57],
        [76],
      ]),
      _row('10-11Y', [
        [62],
        [76],
        [63],
        [84],
      ]),
      _row('12-13Y', [
        [66],
        [82],
        [69],
        [90],
      ]),
    ]),
    'Joggers': SizeChart('Jogger Size Chart', ChartKind.bottoms, _bottoms, [
      _row('2-3Y', [
        [48, 52],
        [58],
        [35],
        [50],
      ]),
      _row('4-5Y', [
        [51, 55],
        [62],
        [42],
        [58],
      ]),
      _row('6-7Y', [
        [54, 58],
        [67],
        [49],
        [66],
      ]),
      _row('8-9Y', [
        [57, 61],
        [72],
        [56],
        [74],
      ]),
      _row('10-11Y', [
        [60, 64],
        [78],
        [62],
        [82],
      ]),
      _row('12-13Y', [
        [64, 68],
        [84],
        [68],
        [88],
      ]),
    ]),
    'Shorts': SizeChart('Shorts Size Chart', ChartKind.bottoms, _bottoms, [
      _row('2-3Y', [
        [48, 52],
        [58],
        [10],
        [26],
      ]),
      _row('4-5Y', [
        [51, 55],
        [62],
        [11],
        [28],
      ]),
      _row('6-7Y', [
        [54, 58],
        [67],
        [12],
        [31],
      ]),
      _row('8-9Y', [
        [57, 61],
        [72],
        [13],
        [34],
      ]),
      _row('10-11Y', [
        [60, 64],
        [78],
        [14],
        [37],
      ]),
      _row('12-13Y', [
        [64, 68],
        [84],
        [15],
        [40],
      ]),
    ]),
    'Jackets': SizeChart('Jacket Size Chart', ChartKind.tops, _tops, [
      _row('2-3Y', [
        [60],
        [40],
        [27],
        [32],
      ]),
      _row('4-5Y', [
        [64],
        [44],
        [29],
        [36],
      ]),
      _row('6-7Y', [
        [70],
        [48],
        [31],
        [40],
      ]),
      _row('8-9Y', [
        [76],
        [52],
        [33],
        [44],
      ]),
      _row('10-11Y', [
        [82],
        [56],
        [35],
        [48],
      ]),
      _row('12-13Y', [
        [88],
        [60],
        [37],
        [52],
      ]),
    ]),
  },
  'Footwear': {
    'Men': SizeChart('Men\'s Footwear Size Chart', ChartKind.footwear, _shoes, [
      _row('6', [
        [6],
        [7],
        [40],
        [24.5],
      ]),
      _row('7', [
        [7],
        [8],
        [41],
        [25.4],
      ]),
      _row('8', [
        [8],
        [9],
        [42],
        [26.2],
      ]),
      _row('9', [
        [9],
        [10],
        [43],
        [27.1],
      ]),
      _row('10', [
        [10],
        [11],
        [44],
        [27.9],
      ]),
      _row('11', [
        [11],
        [12],
        [45],
        [28.8],
      ]),
    ]),
    'Women': SizeChart(
      'Women\'s Footwear Size Chart',
      ChartKind.footwear,
      _shoes,
      [
        _row('3', [
          [3],
          [5],
          [36],
          [22.0],
        ]),
        _row('4', [
          [4],
          [6],
          [37],
          [22.9],
        ]),
        _row('5', [
          [5],
          [7],
          [38],
          [23.7],
        ]),
        _row('6', [
          [6],
          [8],
          [39],
          [24.6],
        ]),
        _row('7', [
          [7],
          [9],
          [40],
          [25.4],
        ]),
        _row('8', [
          [8],
          [10],
          [41],
          [26.2],
        ]),
      ],
    ),
    'Kids': SizeChart(
      'Kids\' Footwear Size Chart',
      ChartKind.footwear,
      _shoes,
      [
        _row('10K', [
          [10],
          [11],
          [28],
          [17.1],
        ]),
        _row('11K', [
          [11],
          [12],
          [29],
          [18.0],
        ]),
        _row('12K', [
          [12],
          [13],
          [30],
          [18.8],
        ]),
        _row('13K', [
          [13],
          [1],
          [31],
          [19.7],
        ]),
        _row('1', [
          [1],
          [2],
          [33],
          [20.5],
        ]),
        _row('2', [
          [2],
          [3],
          [34],
          [21.4],
        ]),
      ],
    ),
  },
};

const Map<ChartKind, List<MeasureStep>> kMeasureSteps = {
  ChartKind.tops: [
    MeasureStep(
      '1. Chest',
      'Measure around the fullest part of your chest.',
      image: AppAssets.measureChest,
      icon: Icons.straighten_rounded,
    ),
    MeasureStep(
      '2. Length',
      'Measure from the highest point of shoulder to hem.',
      image: AppAssets.measureLength,
      icon: Icons.height_rounded,
    ),
    MeasureStep(
      '3. Shoulder',
      'Measure from one shoulder tip to the other.',
      image: AppAssets.measureShoulder,
      icon: Icons.swap_horiz_rounded,
    ),
    MeasureStep(
      '4. Sleeve',
      'Measure from shoulder seam to end of sleeve.',
      image: AppAssets.measureSleeve,
      icon: Icons.open_in_full_rounded,
    ),
  ],
  ChartKind.bottoms: [
    MeasureStep(
      '1. Waist',
      'Measure around your natural waistline, keeping the tape loose.',
      icon: Icons.straighten_rounded,
    ),
    MeasureStep(
      '2. Hip',
      'Measure around the fullest part of your hips.',
      icon: Icons.swap_horiz_rounded,
    ),
    MeasureStep(
      '3. Inseam',
      'Measure from the crotch seam down to the ankle.',
      icon: Icons.height_rounded,
    ),
    MeasureStep(
      '4. Length',
      'Measure from the top of the waistband to the hem.',
      icon: Icons.vertical_align_bottom_rounded,
    ),
  ],
  ChartKind.footwear: [
    MeasureStep(
      '1. Prepare',
      'Place a sheet of paper on the floor against a wall.',
      icon: Icons.description_outlined,
    ),
    MeasureStep(
      '2. Stand',
      'Stand on it with your heel touching the wall.',
      icon: Icons.accessibility_new_rounded,
    ),
    MeasureStep(
      '3. Mark',
      'Mark the tip of your longest toe on the paper.',
      icon: Icons.edit_outlined,
    ),
    MeasureStep(
      '4. Measure',
      'Measure from the wall to the mark — that is your foot length.',
      icon: Icons.straighten_rounded,
    ),
  ],
};

const Map<ChartKind, String> kFitTips = {
  ChartKind.tops:
      'If you are between sizes, we recommend choosing the larger size for a '
      'more comfortable fit.',
  ChartKind.bottoms:
      'Between waist sizes? Choose the larger size — a belt is easier than a '
      'tight waistband.',
  ChartKind.footwear:
      'Measure both feet in the evening and use the longer foot. Add 0.5 cm '
      'if you prefer thicker socks.',
};
