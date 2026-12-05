// Ustawienia serwisu. Zmieniaj tutaj, nie w szablonach.
export const KONFIG = {
  domena: 'https://kodcn.pl',
  nazwa: 'kodcn.pl',

  // Atlas Handlu jeszcze nie działa: gdy ruszy, ustaw true, a ramka z danymi pokaże link do pełnych danych.
  atlas: { wlaczony: false, url: (kod: string, slug: string) => `https://atlashandlu.pl/produkty/${kod}-${slug}/` },

  // Miejsca na sponsora i reklamę: domyślnie wyłączone, żeby nie pokazywać pustych ramek.
  sponsor: false,
  reklamy: false,

  // Fala publikacji (PLAN.md, punkt 8). Indeksowane są: strona główna i strony stałe, działy, pozycje HS4,
  // kody CN8 z synonimami, kody nowe i wygasające w 2027 oraz `kodyTopHandel` kodów o największych obrotach.
  // Pozostałe strony kodów istnieją, ale mają noindex i nie trafiają do mapy witryny.
  fala: { kodyTopHandel: 500 },
};
