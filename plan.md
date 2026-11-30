# خطة تنفيذ الجزء الثاني من Lab 5 (Part II · Problem 2: Library Database, Complex Queries & Website)

> **المشروع:** استكمال نظام المكتبة من Lab 4 لتلبية كافة متطلبات **Lab 5 – Part II (Problem 2)** بما في ذلك سؤال الـ **Bonus** (`book_details` View)، مع الحفاظ على جميع ملفات وصفحات Lab 4 بدون كسر.
> **البيئة المستهدفة:** MariaDB 13.1.2 (أو MySQL 8.0.31+) + Python Flask (`website/.venv`) + Bootstrap 5.

---

## نظرة معمارية على المكونات

```mermaid
flowchart LR
    subgraph DB["MariaDB: library Database"]
        T6["6 جداول Lab 4\n(AUTHOR, PUBLISHER, CATEGORY,\nBOOK, MEMBER, LOAN)"]
        T7["جدول جديد: REVIEW\n(PK, FK CASCADE, CHECK 1..5,\nUNIQUE book_id + member_id)"]
        V1["Bonus VIEW: book_details\n(4-Table Catalogue Join)"]
        T6 --> T7
        T6 --> V1
    end

    subgraph SQL["ملفات SQL المطلوبة للتسليم"]
        DDL["problem2_DDL.sql"] --> DB
        DML["problem2_DML.sql\n(بيانات Lab 4 + 12 تقييم)"] --> DB
        QRY["problem2_Queries.sql\n(استعلامات F2.1 إلى F2.6)"] --> DB
    end

    subgraph WEB["تطبيق الويب Flask (website/)"]
        APP["app.py\n(/lab5/books & /lab5/analytics)"]
        P1["lab5_books.html\n(F2.1, F2.2, F2.3 + Bonus)"]
        P2["lab5_analytics.html\n(F2.4, F2.5, F2.6)"]
        DB --> APP --> P1 & P2
    end

    SQL & WEB --> GH["GitHub Repository\n(Commit & Push)"]
```

---

## المرحلة 1: تحديث هيكل قاعدة البيانات والـ Bonus View (`problem2_DDL.sql`)

**الهدف (1 درجة في الـ Rubric + درجة الـ Bonus):**
الإبقاء على الجداول الستة الحالية (`AUTHOR`, `PUBLISHER`, `CATEGORY`, `BOOK`, `MEMBER`, `LOAN`) بنفس المفاتيح الأجنبية وقواعد `ON DELETE CASCADE`، وإضافة:

1. **جدول `REVIEW`** مع:
   - `review_id INT AUTO_INCREMENT PRIMARY KEY`
   - `FOREIGN KEY (book_id) REFERENCES BOOK(book_id) ON DELETE CASCADE`
   - `FOREIGN KEY (member_id) REFERENCES MEMBER(member_id) ON DELETE CASCADE`
   - `CONSTRAINT chk_rating CHECK (rating BETWEEN 1 AND 5)`
   - `CONSTRAINT uq_book_member UNIQUE (book_id, member_id)`
2. **الـ Bonus View (`book_details`)** الذي يجمع `BOOK` و `AUTHOR` و `PUBLISHER` و `CATEGORY` (مع تضمين `category_id` للربط في الـ Correlated Subqueries داخل `F2.3`).

### الكود المضاف في نهاية `problem2_DDL.sql`

```sql
-- 7. REVIEW Table (Lab 5)
CREATE TABLE REVIEW (
    review_id INT AUTO_INCREMENT PRIMARY KEY,
    book_id INT NOT NULL,
    member_id INT NOT NULL,
    rating INT NOT NULL,
    review_date DATE NOT NULL,
    CONSTRAINT chk_rating CHECK (rating BETWEEN 1 AND 5),
    CONSTRAINT uq_book_member UNIQUE (book_id, member_id),
    FOREIGN KEY (book_id) REFERENCES BOOK(book_id) ON DELETE CASCADE,
    FOREIGN KEY (member_id) REFERENCES MEMBER(member_id) ON DELETE CASCADE
);

-- Bonus: book_details VIEW (4-table join from Lab 4 catalogue)
CREATE VIEW book_details AS
SELECT b.book_id,
       b.title,
       b.price,
       b.publish_year,
       b.author_id,
       a.name AS author_name,
       b.publisher_id,
       p.name AS publisher_name,
       b.category_id,
       c.name AS category_name
FROM BOOK b
JOIN AUTHOR a ON b.author_id = a.author_id
JOIN PUBLISHER p ON b.publisher_id = p.publisher_id
JOIN CATEGORY c ON b.category_id = c.category_id;
```

---

## المرحلة 2: تجهيز البيانات الأولية (Seed Data) (`problem2_DML.sql`)

**الهدف (0.5 درجة في الـ Rubric):**
الإبقاء على جميع صفوف Lab 4 كما هي (لضمان استمرار تحقق شروط Lab 4)، وإضافة **12 تقييماً (`REVIEW`)** موزعة بدقة لتحقيق كل حالة مطلوبة في Lab 5 وإظهار جميع تصنيفات `CASE` الأربعة (`Excellent`, `Good`, `Fair`, `No review`).

### جدول التحقق الرياضي من شروط البيانات

| الشرط المطلوب في Lab 5 | التحقق على بياناتنا |
| :--- | :--- |
| على الأقل 8 تقييمات في `REVIEW` | **12 تقييماً** موزعة على 6 كتب مع احترام `UNIQUE(book_id, member_id)`. |
| كتاب أغلى من متوسط سعر المكتبة | متوسط الـ 10 كتب = `19.05`؛ الكتب `War and Peace (30.00)` و `The Brothers Karamazov (25.00)` و `Anna Karenina (22.00)` و `The Idiot (19.99)` أعلى منه. |
| كتاب بدون أي تقييم | الكتب `7, 8, 9, 10` بدون تقييمات (تُرجع `0` عبر `COALESCE` وتصنيف `'No review'`). |
| كتاب له تقييمان على الأقل بتقييمات مختلفة | الكتاب `1` `(5, 4, 5)`، الكتاب `4` `(4, 5)`، الكتاب `5` `(4, 3)`، الكتاب `3` `(2, 3)`. |
| كتاب متوسط تقييمه أعلى من المتوسط العام للتقييمات | المتوسط العام = `49 / 12 = 4.08`؛ الكتب `2 (5.00)` و `1 (4.67)` و `4 (4.50)` أعلى منه. |
| تغطية جميع تصنيفات `CASE` في F2.5(a) | `Excellent` (كتب 1, 2, 4) — `Good` (كتب 5 بمتوسط `3.50`, 6 بمتوسط `4.00`) — `Fair` (كتاب 3 بمتوسط `2.50`) — `No review` (كتب 7..10). |
| دولة بها مؤلف وليس بها ناشر | `Japan` (`Haruki Murakami` مؤلف ياباني ولا يوجد ناشر من اليابان). |
| تصنيف به كتب بأسعار مختلفة | جميع التصنيفات الثلاثة (`Classic Literature`, `Sci-Fi & Horror`, `Philosophy`) تحتوي كتباً بأسعار مختلفة. |
| عضو استعاراته أكثر من متوسط الأعضاء | إجمالي الاستعارات `12` على `5` أعضاء (شاملاً `Ali Mahmoud` بـ `0` استعارة) = متوسط `2.40`؛ `Taha Mohamed (5)` و `Noor Elhawary (3)` أعلى من المتوسط. |

### الكود المضاف في نهاية `problem2_DML.sql`

```sql
-- 7. Reviews (12 reviews across 6 books; Books 7, 8, 9, 10 have 0 reviews)
INSERT INTO REVIEW (book_id, member_id, rating, review_date) VALUES
(1, 1, 5, '2026-10-20'),
(1, 2, 4, '2026-10-21'),
(1, 3, 5, '2026-10-22'), -- Book 1: 3 reviews (diff ratings), avg 4.67 -> Excellent
(2, 1, 5, '2026-10-23'),
(2, 4, 5, '2026-10-24'), -- Book 2: 2 reviews, avg 5.00 -> Excellent
(4, 1, 4, '2026-10-25'),
(4, 2, 5, '2026-10-26'), -- Book 4: 2 reviews (diff ratings), avg 4.50 -> Excellent
(5, 3, 4, '2026-10-27'),
(5, 4, 3, '2026-10-28'), -- Book 5: 2 reviews (diff ratings), avg 3.50 -> Good
(6, 1, 4, '2026-10-29'), -- Book 6: 1 review, avg 4.00 -> Good
(3, 2, 2, '2026-10-30'),
(3, 3, 3, '2026-10-31'); -- Book 3: 2 reviews (diff ratings), avg 2.50 -> Fair
```

---

## المرحلة 3: كتابة ملف الاستعلامات (`problem2_Queries.sql`)

**المتطلب:** يبدأ الملف بـ `USE library;` وتُكتب جميع استعلامات الصفحات الجديدة مع تعليق `-- F2.1` ... `-- F2.6` قبل كل استعلام حتى يمكن تشغيله مباشرة بـ MySQL/MariaDB client.

```sql
USE library;

-- F2.1 Above the average (scalar subquery + Bonus book_details view)
SELECT bd.title,
       bd.author_name,
       bd.category_name,
       bd.price,
       ROUND((SELECT AVG(price) FROM BOOK), 2) AS avg_library_price
FROM book_details bd
WHERE bd.price > (SELECT AVG(price) FROM BOOK)
ORDER BY bd.price DESC;

-- F2.2 Never borrowed (NOT EXISTS)
-- (a) Books that were never borrowed
SELECT b.book_id, b.title, b.price, b.publish_year
FROM BOOK b
WHERE NOT EXISTS (
    SELECT *
    FROM LOAN l
    WHERE l.book_id = b.book_id
);

-- (b) Members who never borrowed a book
SELECT m.member_id, m.name, m.email, m.join_date
FROM MEMBER m
WHERE NOT EXISTS (
    SELECT *
    FROM LOAN l
    WHERE l.member_id = m.member_id
);

-- F2.3 Best of the category (correlated subquery + Bonus book_details view)
-- (a) Most expensive book in each category
SELECT bd.category_name, bd.title, bd.author_name, bd.price
FROM book_details bd
WHERE bd.price = (
    SELECT MAX(b2.price)
    FROM BOOK b2
    WHERE b2.category_id = bd.category_id
)
ORDER BY bd.price DESC;

-- (b) Books costing more than the average price of their own category
SELECT bd.title,
       bd.category_name,
       bd.author_name,
       bd.price,
       ROUND((SELECT AVG(b2.price) FROM BOOK b2 WHERE b2.category_id = bd.category_id), 2) AS category_avg_price
FROM book_details bd
WHERE bd.price > (
    SELECT AVG(b2.price)
    FROM BOOK b2
    WHERE b2.category_id = bd.category_id
)
ORDER BY bd.category_name ASC, bd.price DESC;

-- F2.4 Active members (derived table, EXISTS)
-- (a) Average number of loans per member (including 0 loans) and members above this average
SELECT ROUND(AVG(t.loan_count), 2) AS avg_loans_per_member
FROM (
    SELECT m.member_id, COUNT(l.loan_id) AS loan_count
    FROM MEMBER m
    LEFT JOIN LOAN l ON m.member_id = l.member_id
    GROUP BY m.member_id
) t;

SELECT m.member_id,
       m.name,
       m.email,
       COUNT(l.loan_id) AS loan_count,
       ROUND((
           SELECT AVG(t.loan_count)
           FROM (
               SELECT COUNT(l2.loan_id) AS loan_count
               FROM MEMBER m2
               LEFT JOIN LOAN l2 ON m2.member_id = l2.member_id
               GROUP BY m2.member_id
           ) t
       ), 2) AS avg_loans_per_member
FROM MEMBER m
LEFT JOIN LOAN l ON m.member_id = l.member_id
GROUP BY m.member_id, m.name, m.email
HAVING COUNT(l.loan_id) > (
    SELECT AVG(t.loan_count)
    FROM (
        SELECT COUNT(l2.loan_id) AS loan_count
        FROM MEMBER m2
        LEFT JOIN LOAN l2 ON m2.member_id = l2.member_id
        GROUP BY m2.member_id
    ) t
)
ORDER BY loan_count DESC;

-- (b) Authors who have at least one book that was borrowed
SELECT a.author_id, a.name, a.country
FROM AUTHOR a
WHERE EXISTS (
    SELECT *
    FROM BOOK b
    JOIN LOAN l ON b.book_id = l.book_id
    WHERE b.author_id = a.author_id
);

-- F2.5 Reviews (LEFT JOIN, CASE, COALESCE, HAVING)
-- (a) Every book with review count, average rating (0 if none), and label
SELECT b.book_id,
       b.title,
       COUNT(r.review_id) AS review_count,
       COALESCE(ROUND(AVG(r.rating), 2), 0) AS avg_rating,
       CASE
           WHEN COUNT(r.review_id) = 0 THEN 'No review'
           WHEN AVG(r.rating) >= 4.5 THEN 'Excellent'
           WHEN AVG(r.rating) >= 3.5 THEN 'Good'
           ELSE 'Fair'
       END AS rating_label
FROM BOOK b
LEFT JOIN REVIEW r ON b.book_id = r.book_id
GROUP BY b.book_id, b.title
ORDER BY avg_rating DESC, review_count DESC;

-- (b) Books whose average rating is higher than the average of all ratings
SELECT b.book_id,
       b.title,
       COUNT(r.review_id) AS review_count,
       ROUND(AVG(r.rating), 2) AS avg_rating,
       ROUND((SELECT AVG(rating) FROM REVIEW), 2) AS overall_avg_rating
FROM BOOK b
JOIN REVIEW r ON b.book_id = r.book_id
GROUP BY b.book_id, b.title
HAVING AVG(r.rating) > (SELECT AVG(rating) FROM REVIEW)
ORDER BY avg_rating DESC;

-- F2.6 Countries and people (UNION, INTERSECT, EXCEPT)
-- (a) Countries of authors and publishers, each once
SELECT country FROM AUTHOR
UNION
SELECT country FROM PUBLISHER
ORDER BY country;

-- (b) Countries that have both an author and a publisher
SELECT country FROM AUTHOR
INTERSECT
SELECT country FROM PUBLISHER
ORDER BY country;

-- (c) Countries that have an author but no publisher
SELECT country FROM AUTHOR
EXCEPT
SELECT country FROM PUBLISHER
ORDER BY country;

-- (d) Names of authors and members with column type, sorted by name
SELECT name, 'Author' AS type FROM AUTHOR
UNION
SELECT name, 'Member' AS type FROM MEMBER
ORDER BY name ASC;
```

> **تنبيه تقني مهم في `F2.5 (a)`:** يجب وضع شرط `WHEN COUNT(r.review_id) = 0 THEN 'No review'` في **بداية** جملة `CASE` قبل `ELSE 'Fair'` حتى لا تحصل الكتب غير المقيّمة على تصنيف `'Fair'` بالخطأ.

---

## المرحلة 4: تطوير صفحات الويب في Flask (`website/`)

**الهدف (درجتان في الـ Rubric: 1 درجة لـ F2.1–F2.3 و 1 درجة لـ F2.4–F2.6):**
الإبقاء على مسارات وقوالب Lab 4 دون تعديل مكسّر، وإضافة مسارين وقالبين جديدين بـ Bootstrap 5:

### 4.1 تعديل `website/app.py`
إضافة قسم `# LAB 5: COMPLEX QUERIES & ANALYTICS (F2.1 - F2.6)` يحتوي على:
1. **`@app.route('/lab5/books', methods=['GET'])` (`lab5_books`):**
   - التحقق من تسجيل الدخول (`if 'user_id' not in session: return redirect(url_for('login'))`).
   - تنفيذ استعلامات:
     - `F2.1`: `above_avg_books` (باستخدام `book_details`) + `library_avg_price`.
     - `F2.2 (a)`: `never_borrowed_books` (`NOT EXISTS`).
     - `F2.2 (b)`: `never_borrowed_members` (`NOT EXISTS`).
     - `F2.3 (a)`: `most_expensive_per_cat` (Correlated Subquery + `book_details`).
     - `F2.3 (b)`: `above_cat_avg_books` (Correlated Subquery + `book_details`).
   - تمريرها إلى `render_template('lab5_books.html', ...)`.

2. **`@app.route('/lab5/analytics', methods=['GET'])` (`lab5_analytics`):**
   - التحقق من تسجيل الدخول.
   - تنفيذ استعلامات:
     - `F2.4 (a)`: `avg_loans_per_member` (Derived Table) + `active_members`.
     - `F2.4 (b)`: `borrowed_authors` (`EXISTS`).
     - `F2.5 (a)`: `book_reviews_summary` (`LEFT JOIN`, `CASE`, `COALESCE`).
     - `F2.5 (b)`: `top_rated_books` (`HAVING` + Scalar Subquery) + `overall_avg_rating`.
     - `F2.6 (a)`: `all_countries` (`UNION`).
     - `F2.6 (b)`: `both_countries` (`INTERSECT`).
     - `F2.6 (c)`: `author_only_countries` (`EXCEPT`).
     - `F2.6 (d)`: `people_directory` (`UNION` مع عمود `type` وترتيب بالاسم).
   - تمريرها إلى `render_template('lab5_analytics.html', ...)`.

### 4.2 إنشاء القوالب الجديدة
- **`website/templates/lab5_books.html`:**
  - شريط تنقل موحد يربط بين `To-Do Home`، `Lab 4`، `Lab 5: Subqueries (F2.1–F2.3)`، `Lab 5: Reviews & Sets (F2.4–F2.6)`، و `Logout`.
  - بطاقة **F2.1** مع شارة متوسط سعر المكتبة وجدول يعرض العنوان، المؤلف، التصنيف، السعر، ومتوسط المكتبة في كل صف مرتباً تنازلياً.
  - قسم **F2.2** بعمودين: الكتب غير المستعارة، والأعضاء الذين لم يستعيروا أبداً (`NOT EXISTS`).
  - قسم **F2.3** بعمودين: أغلى كتاب في كل تصنيف، والكتب الأعلى من متوسط تصنيفها (باستخدام `book_details`).
- **`website/templates/lab5_analytics.html`:**
  - قسم **F2.4**: بطاقة تبرز متوسط الاستعارات لكل عضو (`2.40`) + جدول الأعضاء النشطين + جدول المؤلفين ذوي الكتب المستعارة (`EXISTS`).
  - قسم **F2.5**: جدول تقييمات كل الكتب مع شارات ألوان لـ `rating_label` (`bg-success` لـ `Excellent`، `bg-primary` لـ `Good`، `bg-warning text-dark` لـ `Fair`، `bg-secondary` لـ `No review`) + جدول الكتب المتفوقة على المتوسط العام (`HAVING`).
  - قسم **F2.6**: 3 بطاقات للدول (`UNION`, `INTERSECT`, `EXCEPT`) + جدول الدليل الموحد للمؤلفين والأعضاء مع شارة `Author` / `Member`.

### 4.3 تحديث روابط التنقل
إضافة أزرار/روابط **Lab 5** في:
- `website/templates/index.html`
- `website/templates/lab4_books.html`
- `website/templates/lab4_reports.html`

---

## المرحلة 5: التوثيق (`README.md`) والاختبار الشامل

### 5.1 تحديث `README.md` (1 درجة في الـ Rubric)
- تحديث العنوان والوصف لـ **Lab 5: Complex Queries in SQL & Library Web Application**.
- تحديث هيكل المجلدات وإضافة شرح واضح لكل من `F2.1` إلى `F2.6` وسؤال الـ **Bonus** (`book_details`).
- كتابة أوامر تشغيل واضحة خطوة بخطوة:
  ```bash
  mariadb -u root -p < problem2_DDL.sql
  mariadb -u root -p < problem2_DML.sql
  mariadb -u root -p < problem2_Queries.sql
  cd website
  source .venv/bin/activate
  python app.py
  ```

### 5.2 خطة الاختبار والتحقق (Verification Checklist)
1. **تشغيل سكربتات SQL بدون أي خطأ:**
   ```bash
   mariadb -u root -p < problem2_DDL.sql
   mariadb -u root -p < problem2_DML.sql
   mariadb -u root -p < problem2_Queries.sql
   ```
2. **التحقق من قيود جدول `REVIEW`:**
   - محاولة إدخال `rating = 6` أو `rating = 0` -> يجب أن يفشل بسبب `CHECK`.
   - محاولة إدخال تقييم مكرر لنفس `(book_id, member_id)` -> يجب أن يفشل بسبب `UNIQUE`.
   - التأكد أن نتائج `F2.2` (`NOT EXISTS`) مطابقة تماماً لنتائج `LEFT JOIN` في Lab 4.
3. **التحقق من تطبيق Flask:**
   - فتح `http://127.0.0.1:5000` وتسجيل الدخول.
   - فحص `/lab5/books` و `/lab5/analytics` والتأكد من `HTTP 200 OK` وظهور كافة الجداول والشارات بدون أخطاء.

---

## المرحلة 6: الرفع على GitHub والتسليم

1. التأكد من أن `.gitignore` يستبعد `.env` و `.venv/` وعدم إدراج ملفات PDF غير المطلوبة.
2. مراجعة `git status` والتأكد من وجود كافة الملفات المطلوبة بالأسماء الصحيحة:
   - `problem2_DDL.sql`
   - `problem2_DML.sql`
   - `problem2_Queries.sql`
   - `website/`
   - `README.md`
3. عمل `git add` و `git commit` ثم `git push` على الفرع الجديد داخل المستودع.
4. *(قبل التسليم النهائي للمعيد)* دمج ملفات Part I (`problem1_DDL.sql`, `problem1_DML.sql`, `problem1_Answers.txt`) من زميل الفريق ورفع رابط الريبو النهائي في نموذج التسليم.
