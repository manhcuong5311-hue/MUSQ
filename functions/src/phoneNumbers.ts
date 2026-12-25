/** Telling a phone number from the numbers of a training diary, in the text
 *  members write to their friends (friendsRules.ts, isObjectionable).
 *
 *  Until 2026-12-24 any seven digits close together counted as a phone
 *  number, and that refused half of what people write about training:
 *  "100 110 120", "15-12-10-8", "1800-2000 kcal", "24.12.2026". Now seven
 *  digits are one unless they read as training. In a workout every number
 *  goes on from the one before it (100 110 120); in a phone number the
 *  groups have nothing to do with each other (612 34 56 78).
 *
 *  Some rows can be either: two days of steps ("8432 9120") look like a
 *  number in Hong Kong, a week of sleep scores ("73 80 66 89") like one in
 *  Denmark. Those count as phone numbers. */

const DAY = "(?:0?[1-9]|[12]\\d|3[01])";
/** A day, week, session or set, in the app's languages (Chinese, Japanese and
 *  Korean write the word after the number, which ends a row by itself). */
const LINE_STARTS = "days?|weeks?|months?|wk|w|d|sessions?|sets?|reps?|rounds?|laps?|blocks?|phases?|cycles?|zones?|levels?|lvl|km|pr"
  + "|buổi|tuần|tháng|thứ|ngày|hiệp|bài|ca|tag|woche|monat|zyklus|kw|satz|einheit|jour|semaine|mois|séance"
  + "|d[ií]a|semana|m[eê]s|fase|ciclo|zona|n[ií]vel|s[eé]rie|sesi[oó]n|treino|giorno|settimana|mese|allenamento|hari|minggu|bulan|sesi";

/** Numbers that say what they are, taken out before looking. */
const WRITTEN_OUT = [
  // Dates: "24.12.2026", "12/24/1998", "2026-12-24".
  new RegExp(`(?<![\\d./])${DAY}([./-])${DAY}\\1(?:19|20)\\d\\d(?![./]?\\d)`, "g"),
  new RegExp(`(?<![\\d./])(?:19|20)\\d\\d([./ -])${DAY}\\1${DAY}(?![./]?\\d)`, "g"),
  // "24.12.26", but not the end of "0475 24.12.26"; "02/12 04/12", but not the start of "06/12 34 56 78".
  new RegExp(`(?<![\\d./-])(?<!\\d{3}[ /]{1,3})${DAY}([./-])${DAY}\\1\\d\\d(?![./-]?\\d)`, "g"),
  new RegExp(`(?<![\\d./])(?!0\\d/\\d\\d(?: \\d\\d){3}(?!\\d))${DAY}/${DAY}(?![\\d/])`, "g"),
  // With a unit, or in a word: "1960 kcal", "62.5 kg", "BIG3".
  /(?<![\d.,])\d+(?:[.,]\d+)?(?= ?(?:k?cal|kkal|kg|lbs?|km|cm|ml|min|miles?)(?!\p{L}))|(?<=\p{L})\d(?!\d)/gu,
  // What a line is about: "Week 3 - 60 70 80", "Buổi 12 55/60/65", "5/3/1 60 70 80".
  new RegExp(`(?<=(?<!\\p{L})(?:${LINE_STARTS}) ?)\\d{1,2}(?!\\d)|(?<![\\d./-])5/3/1(?![\\d./-])`, "gu"),
  // Thousands: "1.250.000", "8,432", "12,345.50", "10 000 12 000"; not the end of "0912 345.678".
  /(?<![\d.,])(?<!(?<![\d.,])\d{3,} )(?:[1-9]\d?([.,])\d{3}(?:\1\d{3})?|[1-9]\d\d[.,]\d{3}(?:[.,]000)*)(?:[.,]\d{1,2})?(?!\d|[.,/]\d{3}|[.,]\d)/g,
  /(?<!\d[ .]?)[1-9]\d{0,2} 000(?: [1-9]\d{0,2} \d{3})*(?!\d| \d)/g,
  // Decimals and hours: "82.5", "06.30-08.00", "0600-2200", a half marathon's "21.0975".
  /(?<![\d.,])\d{1,3}[.,](?:\d{1,2}|0975)(?!\d|[.,]\d)/g,
  /(?<![\d-])[0-2]\d[0-5]0 ?[-–] ?[0-2]\d[0-5]0(?![\d-])/g,
  // Steps towards a goal: "8432/10000", "8 432 / 10 000".
  /(?<![\d.,/]|\/ )[1-9]\d{3,4} ?\/ ?\d{1,2}[05]00(?![\d/]| \/)/g,
  /(?<!\d ?)[1-9]\d? \d{3}(?: ?\/ ?[1-9]\d? \d{3})+(?! ?\d)/g,
  // Prices and totals without separators: "1500000".
  /(?<!\d[\s/-]?)[1-9]\d{2,3}0000(?!\d)/g,
];

/** Numbers side by side on a line, with no words between them. A comma and
 *  a space end the row; a "3x" in front is a set's, not the row's; a "+"
 *  right in front is the row's. */
const ROW = /(?<!(?:\d ?[x*]|×) ?\d*)\+?\d+(?:[ \u00A0\u202F().,/|_~·•‐‑‒–—−-]{1,3}\d+)+/gu;

const isYear = (n: number) => n >= 1900 && n < 2100;
const within = (a: number, b: number, times: number) => Math.max(a, b) <= Math.min(a, b) * times;

/** Whether `b` goes on from `a` as in a workout: weights, reps, seconds, body
 *  weights, heartbeats, or a year and its date or its best. */
function goesOn(a: number, b: number): boolean {
  const [low, high] = a < b ? [a, b] : [b, a];
  if (isYear(high)) return isYear(low) || low <= 31 || (a === high && low < 1000);
  if (high > 999) return high < 100_000 && a % 50 === 0 && b % 50 === 0;
  if (high <= 31) return true;
  if (a % 5 === 0 && b % 5 === 0) return low < 100 || within(a, b, 2.5);
  if (high >= 300) return within(a, b, 1.06);
  return low > 99 || within(a, b, high > 99 ? 2 : 1.25);
}

/** Numbers as a workout has them. */
function isWorkout(numbers: number[]): boolean {
  const every = (list: number[], fits: (a: number, b: number) => boolean) => list.slice(1).every((b, i) => fits(list[i], b));
  // "60 80 100", "12-10-8-8".
  if (every(numbers, goesOn)) return true;
  if (numbers.length < 4) return false;
  // Falling or rising all the way: "50/44/35/27", "20 85 130 170".
  const oneWay = every(numbers, (a, b) => a <= b) || every(numbers, (a, b) => a >= b);
  if (oneWay && every(numbers, (a, b) => goesOn(a, b) || within(a, b, 1.7))) return true;
  // A weight and the reps of its sets: "80 12 10 8 8".
  const reps = (list: number[]) => list.every((n) => n <= 31);
  if (reps(numbers.slice(1)) && every(numbers.slice(1), (a, b) => Math.abs(a - b) <= 6)) return true;
  // Weights each with its reps, either first: "100 5 110 5 120 3".
  const [even, odd] = [0, 1].map((half) => numbers.filter((_, i) => i % 2 === half));
  if ((reps(odd) && every(even, goesOn)) || (reps(even) && every(odd, goesOn))) return true;
  // A total and its parts: "575 (200/145/230)".
  const sum = numbers.reduce((a, b) => a + b, 0);
  return sum === numbers[0] * 2 || sum === numbers[numbers.length - 1] * 2;
}

function isPhoneNumber(row: string): boolean {
  const groups: string[] = row.match(/\d+/g) ?? [];
  const numbers = groups.map(Number);
  const [first, second, ...rest] = numbers;
  const digits = groups.join("").length;
  const sized = (min: number, max: number) => groups.every((g) => g.length >= min && g.length <= max);
  if (digits < 7) return false;
  // Weeks or days: "01 02 03 04".
  if (sized(2, 2) && numbers[numbers.length - 1] <= 31 && numbers.slice(1).every((n, i) => n > numbers[i])) return false;
  // A group with a zero in front, but the "000" of "10 000 12 000".
  if (groups.some((g) => /^0\d/.test(g) && g !== "000")) return true;
  // Digit by digit ("5 5 5 1 2 3 4 5 6 7"), or ten sets of a few reps.
  if (sized(1, 1)) return digits > 9 && numbers.slice(1).some((n, i) => Math.abs(n - numbers[i]) > 3);
  if (isWorkout(numbers)) return false;
  const slashes = /^\d+(?: ?\/ ?\d+)+$/.test(row);
  // Protein, carbs and fat, a pulse, a waist: "180/220/60". Phone numbers in three such groups hold a higher one.
  if (groups.length === 3 && sized(2, 3)) {
    return digits === 9 ? first >= (slashes ? 600 : 300) || Math.max(...numbers) >= 600 : groups[1].length === 2 && first >= 400;
  }
  // Calories, then protein, carbs and fat: "2140 / 180 / 220 / 60".
  if (groups.length === 4 && first >= 1000 && first < 5000 && [second, ...rest].every((n) => n >= 10 && n < 600)) return false;
  // Chest, waist, hips, arms, thighs in cm: "104/82/98/36".
  if (groups.length > 3 && (slashes || first > 99) && numbers.every((n) => n >= 20 && n <= 150)) return false;
  // Two lists on a line ("50-55-60 / 10-8-6", "60/70/80 10/8/6"), or a pulse before and after each set ("62/158 64/171").
  const lists = row.split(/ [/|–-] | \(|(?<=\/\d+) (?=\d+\/)|(?<=-\d+) (?=\d+-)/).map((part) => (part.match(/\d+/g) ?? []).map(Number));
  if (lists.length > 1 && lists.every((list) => list.length > 1 && isWorkout(list))) return false;
  if (/^\d{2,3}\/\d{1,3}(?: (?:- )?\d{2,3}\/\d{1,3})+$/.test(row)) return false;
  // More numbers of two or three digits than a phone number has: a week of sleep in minutes.
  if (groups.length > (sized(2, 2) ? 6 : 4) && (sized(2, 2) || sized(3, 3))) return false;
  // Carbs, watts or calories burned of some days: "241 312 187 226". Behind a country code a phone number mostly goes on with 600 or more.
  if (groups.length > 3 && sized(3, 3) && !row.startsWith("+") && numbers.every((n) => n < 600)) return false;
  // Steps of some days ("8432 9120 10233"), or calories from-to ("1780-1920").
  if (groups.length > 2 && sized(4, 5) && numbers.every((n) => n < 60_000)) return false;
  return !(groups.length === 2 && sized(4, 4) && /\d ?[-–—/] ?\d/.test(row) && first < 4000 && first < second && within(first, second, 1.35));
}

export function holdsPhoneNumber(text: string): boolean {
  // Full-width digits and signs, and the long-vowel sign that Japanese keyboards give for a dash.
  let t = text.replace(/[！-～]/g, (c) => String.fromCharCode(c.charCodeAt(0) - 0xfee0)).replace(/(?<=\d)ー(?=\d)/g, "-");
  // A Vietnamese hotline, "1900 54 54 13"; no diet has 1900 kcal from so few grams.
  if (/(?<!\d)1[89]00(?:[ .-]\d\d){3}(?!\d)/.test(t)) return true;
  for (const written of WRITTEN_OUT) t = t.replace(written, " ; ");
  return /\d{7,}/.test(t) || (t.replace(/, /g, " ; ").match(ROW) ?? []).some(isPhoneNumber);
}
