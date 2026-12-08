-- =====================================================================
-- 05_case_update_delete.sql: CASE WHEN, UPDATE, DELETE, ALTER TABLE, DROP TABLE
-- Q5.1-Q5.6 шартты логика (сегменттеу, статус, бонус).
-- Q5.7-Q5.17 деректер мен құрылымды басқару. Өзгерістер BEGIN ... ROLLBACK ішінде
-- орындалады, сондықтан негізгі деректер бұзылмайды. Өзгерісті сақтау үшін
-- соңғы ROLLBACK жолын COMMIT-ке ауыстыру жеткілікті.
-- =====================================================================

-- Q5.1 CASE (сегменттеу): клиенттерді сапар саны мен жұмсаған сомасы бойынша сегменттеу
--      Ішкі сұраныс әр клиенттің сапар санын, сомасын және сегментін табады,
--      сыртқы сұраныс клиенттерді сегмент бойынша санайды.
SELECT segment,
       COUNT(*) AS clients_cnt,
       ROUND(AVG(spent), 0) AS avg_spent,
       SUM(spent) AS total_spent
FROM (
    SELECT client_id,
           SUM(net_amount) AS spent,
           CASE WHEN COUNT(*) >= 4 OR SUM(net_amount) >= 3000000 THEN 'VIP'
                WHEN COUNT(*) >= 2 THEN 'Loyal'
                ELSE 'New' END AS segment
    FROM v_booking_financials
    WHERE booking_status IN ('completed', 'confirmed')
    GROUP BY client_id
) AS client_stats
GROUP BY segment
ORDER BY total_spent DESC;

-- Q5.2 CASE (брондау мерзімі): ұшуға дейін қанша күн бұрын брондалған
SELECT CASE WHEN (t.departure_date - b.booking_date) >= 90 THEN '1) 90+ күн'
            WHEN (t.departure_date - b.booking_date) >= 45 THEN '2) 45-89 күн'
            WHEN (t.departure_date - b.booking_date) >= 15 THEN '3) 15-44 күн'
            ELSE '4) 15 күннен аз' END AS lead_group,
       COUNT(*) AS bookings_cnt,
       ROUND(AVG(v.net_amount), 0) AS avg_booking_value
FROM bookings b
JOIN tours t ON t.tour_id = b.tour_id
JOIN v_booking_financials v ON v.booking_id = b.booking_id
WHERE b.booking_status <> 'cancelled'
GROUP BY lead_group
ORDER BY lead_group;

-- Q5.3 CASE (статус): аяқталған турлардың маржасы бойынша жіктелуі
--      маржа % = (баға - өзіндік құн) * 100 / баға
SELECT CASE WHEN (price_per_person - net_cost_per_person) * 100.0 / price_per_person < 10 THEN 'төмен (<10%)'
            WHEN (price_per_person - net_cost_per_person) * 100.0 / price_per_person <= 18 THEN 'қалыпты (10-18%)'
            ELSE 'жоғары (>18%)' END AS margin_status,
       COUNT(*) AS tours_cnt,
       ROUND(AVG((price_per_person - net_cost_per_person) * 100.0 / price_per_person), 1) AS avg_margin_pct
FROM tours
WHERE tour_status = 'completed'
GROUP BY margin_status
ORDER BY avg_margin_pct;

-- Q5.4 CASE (статус): рейстердің ұшу уақытына сәйкестігі және үлесі
--      Үлесті табу үшін аяқталған рейстердің жалпы саны ішкі сұраныспен есептеледі.
SELECT CASE WHEN delay_minutes <= 15 THEN 'уақытында (<=15 мин)'
            WHEN delay_minutes <= 60 THEN 'шағын кешігу (16-60 мин)'
            ELSE 'үлкен кешігу (>60 мин)' END AS punctuality,
       COUNT(*) AS flights_cnt,
       ROUND(100.0 * COUNT(*)
             / (SELECT COUNT(*) FROM flights WHERE flight_status = 'completed'), 1) AS share_pct
FROM flights
WHERE flight_status = 'completed'
GROUP BY punctuality
ORDER BY flights_cnt DESC;

-- Q5.5 CASE (маусымдық сегменттеу): ұшу маусымы бойынша жолаушылар мен түсім
SELECT CASE WHEN EXTRACT(MONTH FROM t.departure_date) IN (12, 1, 2) THEN 'қыс'
            WHEN EXTRACT(MONTH FROM t.departure_date) IN (3, 4, 5) THEN 'көктем'
            WHEN EXTRACT(MONTH FROM t.departure_date) IN (6, 7, 8) THEN 'жаз'
            ELSE 'күз' END AS season,
       COUNT(DISTINCT t.tour_id) AS tours_cnt,
       SUM(v.participants_cnt) AS travelers,
       SUM(v.net_amount) AS revenue
FROM tours t
JOIN v_booking_financials v ON v.tour_id = t.tour_id
WHERE v.booking_status IN ('completed', 'confirmed')
GROUP BY season
ORDER BY revenue DESC;

-- Q5.6 CASE (бонус): топ жетекшілеріне (lead) пікірдегі гид бағасына қарай бонус деңгейі
SELECT g.full_name,
       COUNT(r.review_id) AS reviews_cnt,
       ROUND(AVG(r.guide_rating), 2) AS avg_guide_rating,
       CASE WHEN AVG(r.guide_rating) >= 4.5 THEN 'бонус 15%'
            WHEN AVG(r.guide_rating) >= 4.0 THEN 'бонус 7%'
            ELSE 'бонус жоқ' END AS bonus_level
FROM guides g
JOIN tour_guides tg ON tg.guide_id = g.guide_id
JOIN bookings b     ON b.tour_id = tg.tour_id
JOIN reviews r      ON r.booking_id = b.booking_id
WHERE tg.assignment_role = 'lead'
GROUP BY g.full_name
ORDER BY avg_guide_rating DESC, g.full_name;

-- =====================================================================
-- Деректерді басқару (BEGIN ... ROLLBACK ішінде)
-- =====================================================================
BEGIN;

-- Q5.7 ALTER TABLE (1): клиенттерге адалдық ұпайлары бағанын қосу
ALTER TABLE clients ADD COLUMN loyalty_points INTEGER NOT NULL DEFAULT 0;

-- Q5.8 UPDATE (1): кемінде бір сапары аяқталған клиенттерге 100 ұпай беру
UPDATE clients
SET loyalty_points = 100
WHERE client_id IN (SELECT client_id FROM bookings WHERE booking_status = 'completed');

-- Q5.9 Тексеру: ұпай алған клиенттер саны
SELECT loyalty_points, COUNT(*) AS clients_cnt
FROM clients
GROUP BY loyalty_points
ORDER BY loyalty_points DESC;

-- Q5.10 ALTER TABLE (2): турпакеттерге «ұсынылған» белгісін қосу
ALTER TABLE tour_packages ADD COLUMN is_featured BOOLEAN NOT NULL DEFAULT FALSE;

-- Q5.11 UPDATE (2): аяқталған брондаулар саны бойынша ең танымал 3 турпакетті белгілеу
UPDATE tour_packages
SET is_featured = TRUE
WHERE package_id IN (
    SELECT t.package_id
    FROM tours t
    JOIN bookings b ON b.tour_id = t.tour_id
    WHERE b.booking_status = 'completed'
    GROUP BY t.package_id
    ORDER BY COUNT(*) DESC, t.package_id
    LIMIT 3
);

-- Q5.12 Тексеру: ұсынылған турпакеттер
SELECT package_id, package_name, is_featured
FROM tour_packages
WHERE is_featured = TRUE
ORDER BY package_id;

-- Q5.13 UPDATE (3): 15 желтоқсаннан кейін ұшатын, әлі сатылып жатқан жағалау және қалалық
--       турлардың бағасын 5% көтеру (мерекелік кезеңде сұраныс жоғары)
UPDATE tours
SET price_per_person = ROUND(price_per_person * 1.05, 0)
WHERE tour_status IN ('scheduled', 'confirmed')
  AND departure_date >= '2026-12-15'
  AND package_id IN (SELECT package_id FROM tour_packages WHERE tour_type IN ('beach', 'city_break'));

-- Q5.14 UPDATE (4): 10 күннен астам бойы бірде-бір сәтті төлемі түспеген «pending» брондауларды жабу
UPDATE bookings
SET booking_status = 'cancelled',
    cancellation_date = '2026-11-22',
    cancellation_reason = 'payment_overdue'
WHERE booking_status = 'pending'
  AND booking_date <= '2026-11-12'
  AND booking_id NOT IN (SELECT booking_id FROM payments WHERE payment_status = 'completed');

-- Q5.15 DELETE: сәтсіз (failed) төлем жазбаларын жою
--       (деректердегі барлық сәтсіз карта төлемдері кейін сәтті қайталанған)
DELETE FROM payments
WHERE payment_status = 'failed';

-- Q5.16 Тексеру: жоюдан кейінгі төлем статустары
SELECT payment_status, COUNT(*) AS payments_cnt
FROM payments
GROUP BY payment_status
ORDER BY payment_status;

-- Q5.17 Уақытша кесте жасау, одан есеп алу және оны DROP TABLE арқылы жою
CREATE TABLE tmp_cancelled_report AS
SELECT b.booking_id, b.cancellation_reason, v.participants_cnt, v.net_amount
FROM bookings b
JOIN v_booking_financials v ON v.booking_id = b.booking_id
WHERE b.booking_status = 'cancelled';

SELECT cancellation_reason, COUNT(*) AS bookings_cnt, SUM(net_amount) AS lost_amount
FROM tmp_cancelled_report
GROUP BY cancellation_reason
ORDER BY lost_amount DESC;

DROP TABLE tmp_cancelled_report;

-- Барлық өзгерістерді қайтару (деректер бастапқы күйіне оралады)
ROLLBACK;
