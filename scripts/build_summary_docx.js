// Builds the management summary as a Word document.
const fs = require('fs');
const {
  Document, Packer, Paragraph, TextRun, HeadingLevel, Table, TableRow, TableCell,
  WidthType, ShadingType, BorderStyle, LevelFormat, ExternalHyperlink, AlignmentType,
} = require('docx');

const FONT = 'Calibri';
const p = (text, opts = {}) => new Paragraph({ spacing: { after: 120 }, ...opts, children: [new TextRun({ text, font: FONT, size: 22 })] });
const rich = (runs, opts = {}) => new Paragraph({ spacing: { after: 120 }, ...opts, children: runs.map(r => new TextRun({ font: FONT, size: 22, ...r })) });
const h = text => new Paragraph({ heading: HeadingLevel.HEADING_1, children: [new TextRun({ text })] });
const link = (text, url) => new ExternalHyperlink({ link: url, children: [new TextRun({ text, style: 'Hyperlink', font: FONT, size: 22 })] });

const rows = [
  ['About 1 in 5 stays buy a dining package', '20% of 28,242 completed resort stays booked half board or full board'],
  ['Stay length matters most', '12% of 1-2 night stays buy a package vs 31-33% of stays of 5+ nights; each extra night raises the odds about 10%'],
  ['Families buy more', 'Families with kids buy at a higher rate at every stay length (39% vs 30% for 5-7 nights); 1.7x the odds'],
  ['Groups and tour operators lead', 'Group bookings have 4.3x the odds of online travel agency bookings; tour operators 2.0x; corporate 0.55x'],
  ['Summer is peak season for dining', 'Dining package rate peaks in August (30%) and is lowest in January (10%)'],
  ['Tour operator guests stay longest', '6.2 nights on average vs 2.2 for corporate guests; overall average 4.2 nights'],
  ['Few guests come back', 'Repeat guests are 5.4% of stays; 27% of corporate stays are repeats vs 1-3% of group, tour and online bookings'],
  ['Repeat guests spend less', 'Repeat guests stay 2.3 nights vs 4.3 and bring in less than half the room revenue per stay'],
  ['Keys visitors spend half outside the room', 'Islamorada visitors spent $560 of $1,120 per person outside lodging in 2025; Keys-wide 53%'],
];
const W = [3000, 6360];
const border = { style: BorderStyle.SINGLE, size: 4, color: 'BFBFBF' };
const borders = { top: border, bottom: border, left: border, right: border };
const cell = (text, w, header) => new TableCell({
  width: { size: w, type: WidthType.DXA }, borders,
  shading: header ? { type: ShadingType.CLEAR, color: 'auto', fill: '1F4E79' } : undefined,
  margins: { top: 60, bottom: 60, left: 100, right: 100 },
  children: [new Paragraph({ children: [new TextRun({ text, font: FONT, size: 20, bold: header, color: header ? 'FFFFFF' : undefined })] })],
});
const table = new Table({
  width: { size: 9360, type: WidthType.DXA }, columnWidths: W,
  rows: [new TableRow({ tableHeader: true, children: [cell('Finding', W[0], true), cell('Evidence', W[1], true)] }),
         ...rows.map(([a, b]) => new TableRow({ children: [cell(a, W[0]), cell(b, W[1])] }))],
});

const recs = [
  ['Offer dining packages at booking to 5+ night stays and families. ', 'They buy at 2-3x the rate of short stays.'],
  ['Sell short stays a la carte at check-in. ', '1-2 night stays are 38% of stays but rarely buy packages. A dinner credit, happy hour or breakfast-to-dinner upgrade fits them better.'],
  ['Push 3-4 night stays to 5. ', 'Dining uptake nearly doubles from 3-4 nights (17%) to 5-7 nights (31%). "Stay 5, get a dinner" offers move guests across that line.'],
  ['Build meal-inclusive packages with group planners and tour operators. ', 'These channels already buy at 2-4x the online rate.'],
  ['Start a leisure loyalty program. ', 'Repeat business comes almost entirely from short corporate stays. Target return offers at families and long-stay guests.'],
  ['Give corporate guests quick options. ', 'Grab-and-go breakfast and bar specials fit 2-night business stays better than meal plans.'],
];
const doc = new Document({
  styles: {
    default: { document: { run: { font: FONT, size: 22 } } },
    paragraphStyles: [
      { id: 'Title', name: 'Title', basedOn: 'Normal', run: { font: FONT, size: 40, bold: true, color: '1F4E79' }, paragraph: { spacing: { before: 0, after: 80 }, keepNext: true } },
      { id: 'Heading1', name: 'Heading 1', basedOn: 'Normal', next: 'Normal', quickFormat: true, run: { font: FONT, size: 28, bold: true, color: '1F4E79' }, paragraph: { spacing: { before: 280, after: 100 }, keepNext: true, outlineLevel: 0 } },
    ],
  },
  numbering: { config: [{ reference: 'recs', levels: [{ level: 0, format: LevelFormat.DECIMAL, text: '%1.', alignment: AlignmentType.LEFT, style: { paragraph: { indent: { left: 360, hanging: 360 } } } }] },
                        { reference: 'links', levels: [{ level: 0, format: LevelFormat.BULLET, text: '•', alignment: AlignmentType.LEFT, style: { paragraph: { indent: { left: 360, hanging: 360 } } } }] }] },
  sections: [{
    properties: { page: { size: { width: 12240, height: 15840 }, margin: { top: 1080, bottom: 1080, left: 1440, right: 1440 } } },
    children: [
      new Paragraph({ heading: HeadingLevel.TITLE, children: [new TextRun({ text: 'Keeping Guests In-House: What Drives Resort Dining and Repeat Stays' })] }),
      rich([{ text: 'Prepared by Brandon Means · November 28, 2026', color: '595959' }], { spacing: { after: 200 } }),

      h('The short answer'),
      p('The guests most likely to eat on property are the ones who stay longest: families, groups and tour-operator guests on stays of 5 nights or more. Short stays and business travelers rarely buy dining packages, and the resort\'s best leisure guests almost never come back.'),
      p('In the Keys this matters: about half of what a visitor spends on a trip goes outside the room. This summary uses 28,242 real completed stays from a public resort hotel dataset and Monroe County visitor surveys.'),

      h('What the data shows'),
      table,

      h('What it means for an Islamorada resort'),
      p('The biggest lever is length of stay. Getting a 3-4 night guest to stay 5 nights nearly doubles the chance they book dining. The front desk and reservations team can sell the right offer to the right guest: packages for long stays and families, a la carte offers for short stays, and quick options for business travelers.'),

      h('Recommendations'),
      ...recs.map(([b, t]) => rich([{ text: b, bold: true }, { text: t }], { numbering: { reference: 'recs', level: 0 }, spacing: { after: 80 } })),

      h('Data and method'),
      p('Guest data comes from the Hotel Booking Demand dataset (Antonio, Almeida and Nunes, 2019): real bookings from a resort hotel in the Algarve, Portugal, July 2015 to August 2017. Keys spending comes from Monroe County Tourist Development Council visitor profile studies. The data was cleaned and analyzed in R (tidyverse, ggplot2), with a logistic regression for dining package purchases.'),
      rich([{ text: 'Limitations: ', bold: true }, { text: 'US hotels do not publish guest-level data, so the guest patterns come from a Portugal resort and exact percentages will differ in the Keys. A meal plan booked in advance stands in for on-property spending; restaurant, bar and spa spending during the stay is not in the data. The model explains part of guest choice (pseudo R-squared 0.09). Correlations show what moves together, not what causes what.' }]),
      rich([{ text: 'See the work:', bold: true }], { spacing: { after: 60 } }),
      new Paragraph({ numbering: { reference: 'links', level: 0 }, children: [link('Interactive dashboard (Tableau Public)', 'https://public.tableau.com/app/profile/brandon.means/viz/KeepingGuestsIn-HouseResortGuestSpendingAnalysis/KeepingGuestsIn-HouseWhatDrivesResortDiningPackagesandRepeatStays')] }),
      new Paragraph({ numbering: { reference: 'links', level: 0 }, children: [link('Full project, data and code (GitHub)', 'https://github.com/brandonlmeans/resort-guest-spending-analysis')] }),
    ],
  }],
});

Packer.toBuffer(doc).then(b => { fs.writeFileSync(process.argv[2], b); console.log('wrote', process.argv[2]); });
