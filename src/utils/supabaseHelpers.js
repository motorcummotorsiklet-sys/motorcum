// Supabase (PostgREST) varsayılan 1000 satır limitini aşmak için
// sorgudaki tüm kayıtları 1000'erli sayfalar halinde çeker.
// Not: Sayfa sınırlarında satır kaymaması için buildQuery içinde kararlı .order()
// (tercihen son kırıcı olarak .order('id')) kullanılmalıdır.
export async function tumKayitlariCek(buildQuery, sayfaBoyutu = 1000) {
  const tumVeri = []
  let baslangic = 0

  while (true) {
    const { data, error } = await buildQuery().range(baslangic, baslangic + sayfaBoyutu - 1)
    if (error) return { data: null, error }
    if (!data || data.length === 0) break
    tumVeri.push(...data)
    if (data.length < sayfaBoyutu) break
    baslangic += sayfaBoyutu
    if (baslangic >= 100000) break
  }

  return { data: tumVeri, error: null }
}

// Uzun ID listeleriyle .in() sorgularında hem URL uzunluk limitini (HTTP 414)
// hem de 1000 satır limitini aşmak için ID listesini parçalayarak tüm kayıtları çeker.
export async function inIleTumKayitlariCek(buildQueryWithChunk, idListesi, parcaBoyutu = 150) {
  if (!idListesi || idListesi.length === 0) return { data: [], error: null }

  const tumVeri = []
  for (let i = 0; i < idListesi.length; i += parcaBoyutu) {
    const dilim = idListesi.slice(i, i + parcaBoyutu)
    const { data, error } = await tumKayitlariCek(() => buildQueryWithChunk(dilim))
    if (error) return { data: null, error }
    if (data && data.length > 0) tumVeri.push(...data)
  }

  return { data: tumVeri, error: null }
}
