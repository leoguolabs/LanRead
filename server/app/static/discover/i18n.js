export const DEFAULT_LANGUAGE = "zh-Hans";
export const LANGUAGES = {
  "zh-Hans": "简体中文",
  "zh-Hant": "繁體中文",
  en: "English",
  ja: "日本語",
  ko: "한국어",
  hi: "हिन्दी",
};

function chineseScript(value) {
  if (typeof value !== "string") return value;
  const parts = value.toLowerCase().split(/[-_]/);
  if (parts[0] !== "zh") return value;
  if (parts.includes("hans")) return DEFAULT_LANGUAGE;
  return parts.some((part) => ["hant", "tw", "hk", "mo"].includes(part)) ? "zh-Hant" : DEFAULT_LANGUAGE;
}

export function interfaceLanguage(requested, saved, browser) {
  const preferred = [requested, saved].map(chineseScript).find((value) => Object.hasOwn(LANGUAGES, value));
  return preferred ?? (chineseScript(browser) === "zh-Hant" ? "zh-Hant" : DEFAULT_LANGUAGE);
}

export function message(messages, key, values = {}) {
  return (messages[key] ?? key).replace(/\{([a-z]+)\}/g, (token, field) =>
    Object.hasOwn(values, field) ? String(values[field]) : token,
  );
}

export function chooseGuideLanguage(versions, requested, locale) {
  const fallback = locale === "zh-Hant" ? [DEFAULT_LANGUAGE, "en"] : ["en", DEFAULT_LANGUAGE];
  return [...new Set([chineseScript(requested), locale, ...fallback, ...Object.keys(versions)])]
    .find((language) => language && /^[0-9a-f]{64}$/.test(versions[language]));
}

export function resourceName(file, language) {
  return language === DEFAULT_LANGUAGE ? file : file.replace(/\.(xml|webmanifest)$/, "." + language + ".$1");
}
