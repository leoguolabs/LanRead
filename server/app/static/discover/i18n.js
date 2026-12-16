export const DEFAULT_LANGUAGE = "zh-Hans";
export const LANGUAGES = {
  "zh-Hans": "简体中文",
  en: "English",
  ja: "日本語",
  ko: "한국어",
  hi: "हिन्दी",
};

export function interfaceLanguage(requested, saved) {
  return [requested, saved].find((value) => Object.hasOwn(LANGUAGES, value)) ?? DEFAULT_LANGUAGE;
}

export function message(messages, key, values = {}) {
  return (messages[key] ?? key).replace(/\{([a-z]+)\}/g, (token, field) =>
    Object.hasOwn(values, field) ? String(values[field]) : token,
  );
}

export function chooseGuideLanguage(versions, requested, locale) {
  return [...new Set([requested, locale, "en", DEFAULT_LANGUAGE, ...Object.keys(versions)])]
    .find((language) => language && /^[0-9a-f]{64}$/.test(versions[language]));
}

export function resourceName(file, language) {
  return language === DEFAULT_LANGUAGE ? file : file.replace(/\.(xml|webmanifest)$/, "." + language + ".$1");
}
