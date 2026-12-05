// Typowe pytania przy konkretnych kodach, pisane ręcznie. Odpowiedź to HTML (linki do kodów: /kod/…, zamieniane przy budowaniu).
// Kody w odpowiedziach sprawdza `npm run sprawdz`: każdy musi istnieć w CN 2027.

export const PYTANIA_KODOW: Record<string, { p: string; o: string }[]> = {
  '94036010': [
    { p: 'Jaki kod CN ma stół do jadalni?', o: 'Drewniany stół do jadalni albo salonu ma kod [[94036010]]. Stół metalowy ma kod [[94032080]], a stół z tworzywa sztucznego [[94037000]]. Liczy się materiał, z którego zrobiona jest zasadnicza część mebla.' },
    { p: 'Czy krzesła do jadalni mają ten sam kod?', o: 'Nie. Meble do siedzenia są w pozycji 9401: krzesło z drewnianą ramą, tapicerowane, ma kod [[94016100]], a bez tapicerki [[94016900]].' },
    { p: 'Komoda do sypialni czy do salonu: który kod?', o: 'CN dzieli meble drewniane według pomieszczenia, do którego są przeznaczone. Komoda do sypialni ma kod [[94035000]], a do salonu albo jadalni [[94036010]].' },
  ],
  '85076090': [
    { p: 'Jaki kod CN ma bateria do roweru elektrycznego od 2027?', o: 'Gotowy akumulator litowo-jonowy, czyli połączone ogniwa z obudową i elektroniką, ma od 1 stycznia 2027 kod [[85076090]]. Pojedyncze, niepołączone ogniwa bez obudowy i elektroniki mają nowy kod [[85076010]]. Do końca 2026 oba rodzaje miały wspólny kod [[85076000]].' },
    { p: 'Czy zużyte akumulatory też mają ten kod?', o: 'Nie. Zużyte akumulatory oraz ich odpady i złom należą do pozycji 8549 (odpady elektryczne i elektroniczne).' },
  ],
  '85076000': [
    { p: 'Jakim kodem zastąpić 8507 60 00 od 1 stycznia 2027?', o: 'To zależy od towaru. Pojedyncze, niepołączone ogniwa litowo-jonowe bez obudowy i elektroniki mają kod [[85076010]]. Wszystkie pozostałe akumulatory litowo-jonowe, np. pakiety do rowerów, samochodów i magazynów energii, mają kod [[85076090]].' },
  ],
  '84713000': [
    { p: 'Jaki kod CN ma laptop?', o: 'Laptop i notebook mają kod [[84713000]]: przenośne maszyny do automatycznego przetwarzania danych o masie do 10 kg. Ten sam kod mają zwykle tablety.' },
    { p: 'A smartfon?', o: 'Smartfon ma osobny kod [[85171300]], w pozycji 8517 (telefony i urządzenia do przesyłania danych).' },
  ],
};
