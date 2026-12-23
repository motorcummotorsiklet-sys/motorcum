-- Aynı plakanın farklı müşterilere kaydedilebilmesi (araç satışı / devri),
-- ancak aynı müşteriye tekrar kaydedilememesi için araclar tablosu kısıt güncellemesi.
-- Mevcut hiçbir veriyi silmez veya değiştirmez.

-- 1) araclar tablosunda sadece "plaka" kolonuna bağlı eski UNIQUE constraint'i kaldır
DO $$
DECLARE
  r RECORD;
BEGIN
  FOR r IN
    SELECT con.conname
    FROM pg_constraint con
    JOIN pg_class rel ON rel.oid = con.conrelid
    JOIN pg_namespace nsp ON nsp.oid = rel.relnamespace
    WHERE nsp.nspname = 'public'
      AND rel.relname = 'araclar'
      AND con.contype = 'u'
      AND (
        SELECT array_agg(att.attname::text ORDER BY att.attnum)
        FROM unnest(con.conkey) AS colnum
        JOIN pg_attribute att ON att.attrelid = con.conrelid AND att.attnum = colnum
      ) = ARRAY['plaka']
  LOOP
    EXECUTE format('ALTER TABLE public.araclar DROP CONSTRAINT IF EXISTS %I', r.conname);
  END LOOP;
END $$;

-- 2) Constraint dışında tek başına "plaka" üzerinde tanımlı UNIQUE INDEX varsa kaldır
DO $$
DECLARE
  idx RECORD;
BEGIN
  FOR idx IN
    SELECT i.relname AS index_name
    FROM pg_index ix
    JOIN pg_class t ON t.oid = ix.indrelid
    JOIN pg_class i ON i.oid = ix.indexrelid
    JOIN pg_namespace n ON n.oid = t.relnamespace
    LEFT JOIN pg_constraint c ON c.conindid = ix.indexrelid
    WHERE n.nspname = 'public'
      AND t.relname = 'araclar'
      AND ix.indisunique = true
      AND ix.indisprimary = false
      AND c.oid IS NULL
      AND (
        SELECT array_agg(a.attname::text ORDER BY a.attnum)
        FROM unnest(ix.indkey) AS colnum
        JOIN pg_attribute a ON a.attrelid = t.oid AND a.attnum = colnum
      ) = ARRAY['plaka']
  LOOP
    EXECUTE format('DROP INDEX IF EXISTS public.%I', idx.index_name);
  END LOOP;
END $$;

-- 3) Aynı plakanın sadece aynı müşteride tekrar edilmesini engelleyen yeni UNIQUE INDEX ekle
CREATE UNIQUE INDEX IF NOT EXISTS araclar_musteri_plaka_unique
ON public.araclar (musteri_id, REPLACE(UPPER(TRIM(plaka)), ' ', ''));
