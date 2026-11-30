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
-- (a) Average number of loans per member (including 0 loans)
SELECT ROUND(AVG(t.loan_count), 2) AS avg_loans_per_member
FROM (
    SELECT m.member_id, COUNT(l.loan_id) AS loan_count
    FROM MEMBER m
    LEFT JOIN LOAN l ON m.member_id = l.member_id
    GROUP BY m.member_id
) t;

-- Members who have more loans than this average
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
