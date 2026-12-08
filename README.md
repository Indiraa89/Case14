# Case 14: Travel Agency Management System (Saryarka Voyage)

SQL және деректер қорын басқару пәнінің қорытынды емтихан жобасы.
Орындаған: Мұрат Индира, ИС-25-6К. ДҚБЖ: PostgreSQL.

Жоба халықаралық турлар мен турпакеттер сататын турагенттіктің (ойдан шығарылған Saryarka Voyage) деректер қорын модельдейді: елдер мен бағыттар, қонақүйлер, рейстер, гидтер, көлік, турпакеттер мен нақты күнге жоспарланған турлар, клиенттер, брондаулар, жолаушылар, төлемдер, сақтандыру, жеңілдіктер және пікірлер. Қордың үстінде басшылыққа арналған есептер жазылған: ең сұранысқа ие елдер мен бағыттар, рентабельді турлар, клиенттердің маусымдық белсенділігі.

## Жоба құрылымы

```
Case14/
├── README.md
├── database/
│   ├── 01_create_tables.sql        CREATE DATABASE, CREATE TABLE (18 кесте, PK/FK, шектеулер)
│   ├── 02_insert_data.sql          INSERT INTO тест деректері (2883 жазба)
│   └── 03_constraints.sql          ALTER TABLE ... CHECK, индекстер, v_booking_financials view, тексеру сұраныстары
├── queries/
│   ├── 01_basic_queries.sql        SELECT, DISTINCT, ORDER BY, LIMIT
│   ├── 02_filtering.sql            WHERE, AND/OR/NOT, BETWEEN, IN, LIKE, IS NULL
│   ├── 03_aggregation.sql          COUNT/SUM/AVG/MIN/MAX, GROUP BY, HAVING
│   ├── 04_joins.sql                INNER, LEFT, RIGHT, FULL OUTER JOIN (UNION)
│   ├── 05_case_update_delete.sql   CASE, UPDATE, DELETE, ALTER TABLE, DROP TABLE
│   └── 06_business_analysis.sql    басшылыққа арналған бизнес-есептер
├── docs/
│   ├── Техникалық_құжаттама.docx   бизнес-сценарий, жүйе сипаттамасы, ERD, кестелер сөздігі
│   ├── project_brief.md            бизнес-сценарий (markdown нұсқасы)
│   ├── database_documentation.md   кестелер сөздігі, нормализация, шектеулер (markdown нұсқасы)
│   ├── erd.png                     ERD диаграммасы
│   └── Отчет.docx                  қорытынды бизнес-есеп (10 қорытынды мен ұсыныс)
├── results/
│   ├── query_results/              әр сұраныс файлының нәтижесі (.md) және execution_results.pdf
│   └── analysis_summary.md         нәтижелердің қысқаша жиынтығы
└── presentation/
    ├── презентация.pptx            қорғауға арналған презентация (10 слайд)
    └── презентация.pdf             сол презентацияның PDF нұсқасы
```

## Тапсырылатын материалдар

| № | Материал | Файл |
|---|---|---|
| 1 | Technical Documentation | `docs/Техникалық_құжаттама.docx` |
| 2 | ERD Diagram | `docs/erd.png` |
| 3 | Database Structure SQL | `database/01_create_tables.sql`, `database/03_constraints.sql` |
| 4 | Data Insert SQL | `database/02_insert_data.sql` |
| 5 | Queries SQL File | `queries/01_basic_queries.sql` ... `queries/06_business_analysis.sql` |
| 6 | Execution Screenshots | `results/query_results/execution_results.pdf` |
| 7 | Final Business Report | `docs/Отчет.docx` |
| 8 | Project Presentation | `presentation/презентация.pptx`, `presentation/презентация.pdf` |

## Іске қосу

pgAdmin-де (Query Tool) немесе psql-де файлдарды мына ретпен орындау керек:

1. `database/01_create_tables.sql`: алдымен `CREATE DATABASE saryarka_travel;` жолын орындап, `saryarka_travel` қорына қосылу, содан кейін файлдың қалғанын орындау.
2. `database/02_insert_data.sql`: деректерді енгізу.
3. `database/03_constraints.sql`: қосымша шектеулер, индекстер және `v_booking_financials` view-ы.
4. `queries/01` ... `queries/06`: сұраныстар.

psql арқылы:

```bash
createdb saryarka_travel
psql -d saryarka_travel -f database/01_create_tables.sql
psql -d saryarka_travel -f database/02_insert_data.sql
psql -d saryarka_travel -f database/03_constraints.sql
psql -d saryarka_travel -f queries/06_business_analysis.sql
```

05 және 06 файлдар `v_booking_financials` view-ын пайдаланады, сондықтан 03 файл олардан бұрын орындалуы тиіс. View әр брондаудың жолаушылар санын, жалпы сомасын, жеңілдігін және жеңілдіктен кейінгі сомасын есептейді (брондау сомасы кестеде бөлек сақталмайды, 3NF). 05 файлдағы UPDATE, DELETE, ALTER, DROP командалары `BEGIN ... ROLLBACK` ішінде орындалады, сондықтан негізгі деректер өзгермейді; өзгерісті сақтау үшін соңғы жолды `COMMIT` деп ауыстыру жеткілікті.

## Тапсырма талаптарына сәйкестік

| Талап | Орындалуы |
|---|---|
| 15 міндетті кесте, кемінде 10-15 кесте | 18 кесте: 15 міндетті + `airlines`, `package_hotels`, `tour_guides` |
| Деректер көлемі | клиенттер 284, брондаулар 351, жолаушылар 780, төлемдер 628, анықтамалықтар 14-35 жазба |
| PK/FK, 1:M және M:M | барлық кестеде PK, байланыстар FK арқылы; M:M аралық кестелер арқылы (package_hotels, tour_guides, booking_participants) |
| NOT NULL, UNIQUE, DEFAULT, CHECK | барлығы қолданылған |
| Сүзу: 8+ сұраныс, 2-уі көп шартты | 14 сұраныс (Q1.1-Q1.5, Q2.1-Q2.9), көп шартты Q2.5, Q2.6 |
| Агрегаттау: 5+ | 6 сұраныс (Q3.1-Q3.6) |
| GROUP BY 5+ және HAVING 5+ (WHERE-пен бірге) | 6 GROUP BY (Q3.7-Q3.12), 9 HAVING (Q3.13-Q3.21) |
| JOIN: 8+, 2-уі 3+ кесте | 12 сұраныс (Q4.1-Q4.12), FULL OUTER JOIN UNION арқылы (Q4.6) |
| CASE: 4+ | 6 сұраныс (Q5.1-Q5.6): сегменттеу, статус, бонус |
| UPDATE 2, DELETE 1, ALTER 2, DROP 1 | 4 UPDATE, 1 DELETE, 2 ALTER, 1 DROP (Q5.7-Q5.17) |
| 10 бизнес-қорытынды | `docs/Отчет.docx`, сұраныстар `queries/06_business_analysis.sql` |

## Деректер туралы

Барлық деректер оқу мақсатында ойдан шығарылған. Елдер тізімі, визалық режим, Schengen сақтандыру талабы және маусымдылық ашық дереккөздерге сүйенеді (`docs/project_brief.md` соңында). Қонақүй, сақтандырушы, тасымалдаушы атаулары және клиенттер ойдан шығарылған.
