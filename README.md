# Lab 5: Complex Queries in SQL & Library Web Application (Part II)

- **Student Names:** Taha Mohamed, Noor Elhawary
- **Student IDs:** `2304236`, `2304253`
- **Course:** Introduction to Database Systems (Computer and Communications Engineering)
- **Institution:** Alexandria National University (ANU)

---

## Project Structure

```text
lab5-2304236/
├── problem2_DDL.sql        # 7-table library schema (incl. REVIEW + CHECK/UNIQUE/CASCADE) + Bonus book_details VIEW
├── problem2_DML.sql        # Seed data for all 7 tables (Lab 4 rows + 12 reviews covering all Lab 5 cases)
├── problem2_Queries.sql    # All SQL queries for Lab 5 pages (F2.1 – F2.6)
├── README.md               # Step-by-step setup and execution guide
└── website/                # Flask web application (continuing from Lab 4)
    ├── app.py              # Backend routes for Auth, Lab 3, Lab 4, and Lab 5 (/lab5/books & /lab5/analytics)
    ├── requirements.txt    # Python dependencies
    ├── .env                # Local database credentials (excluded from Git)
    └── templates/
        ├── index.html          # Main dashboard with Lab 4 & Lab 5 navigation
        ├── lab4_books.html     # Lab 4: Search & Full Catalogue
        ├── lab4_reports.html   # Lab 4: Reports, Loans, Top Stats & Authors
        ├── lab5_books.html     # Lab 5: F2.1 Above Average, F2.2 Never Borrowed, F2.3 Category Leaders
        └── lab5_analytics.html # Lab 5: F2.4 Active Members, F2.5 Reviews, F2.6 Countries & People
```

---

## Implemented Features (Part II · Problem 2: Library Database)

### Schema & Bonus View (`problem2_DDL.sql`)
- Keeps all 6 Lab 4 tables (`AUTHOR`, `PUBLISHER`, `CATEGORY`, `BOOK`, `MEMBER`, `LOAN`) with their `ON DELETE CASCADE` foreign keys.
- Adds the 7th table **`REVIEW`** (`review_id`, `book_id`, `member_id`, `rating`, `review_date`) with:
  - `ON DELETE CASCADE` on `book_id` and `member_id`.
  - `CHECK (rating BETWEEN 1 AND 5)`.
  - `UNIQUE (book_id, member_id)` so a member can review a book only once.
- **Bonus:** Defines **`CREATE VIEW book_details`** joining `BOOK`, `AUTHOR`, `PUBLISHER`, and `CATEGORY`, and uses it in **F2.1** and **F2.3** instead of repeating the 4-table `JOIN`.

### New Website Pages (`F2.1` – `F2.6`)
- **F2.1 — Above the Average (`/lab5/books`):** Scalar subquery using `book_details` to list books costing more than the library average price (most expensive first), showing title, price, and library average price in every row.
- **F2.2 — Never Borrowed (`/lab5/books`):** Uses `NOT EXISTS` to list (a) books never borrowed and (b) members who never borrowed a book, producing the exact same rows as Lab 4's `LEFT JOIN`.
- **F2.3 — Best of the Category (`/lab5/books`):** Correlated subqueries using `book_details` to find (a) the most expensive book per category and (b) books costing more than the average price of their own category.
- **F2.4 — Active Members (`/lab5/analytics`):**
  - (a) Derived table (`FROM (SELECT ...) t` with `LEFT JOIN`) computing average loans per member (counting 0-loan members) and listing members exceeding that average.
  - (b) `EXISTS` query listing authors with at least one borrowed book.
- **F2.5 — Reviews (`/lab5/analytics`):**
  - (a) `LEFT JOIN`, `COALESCE`, and `CASE` showing every book's review count, average rating (`0` if unreviewed), and rating label (`Excellent` >= 4.5, `Good` >= 3.5, `Fair` otherwise, `No review` if 0 reviews).
  - (b) `HAVING` with scalar subquery listing books whose average rating exceeds the overall average of all ratings.
- **F2.6 — Countries & People (`/lab5/analytics`):**
  - (a) `UNION` of author and publisher countries (distinct).
  - (b) `INTERSECT` of countries having both an author and a publisher.
  - (c) `EXCEPT` of countries having an author but no publisher.
  - (d) `UNION` directory combining authors and members with a `type` column (`'Author'` or `'Member'`), sorted alphabetically by name.

---

## Setup & Execution Instructions

### 1. Database Setup (MariaDB / MySQL 8.0.31+)
Build the `library` schema, insert the seed data, and optionally test all Lab 5 queries directly from the CLI:

```bash
mariadb -u root -p < problem2_DDL.sql
mariadb -u root -p < problem2_DML.sql
mariadb -u root -p < problem2_Queries.sql
```

*(Ensure the `registration` database for user authentication/To-Do features is also initialized as configured in `website/.env`.)*

### 2. Environment Configuration
Inside `website/`, create a `.env` file with your local database credentials:

```env
DB_HOST=127.0.0.1
DB_USER=root
DB_PASSWORD=your_password
DB_NAME=registration
SECRET_KEY=your_secret_key
```

### 3. Running the Flask Application
Navigate to `website/`, activate the virtual environment, install dependencies, and run the server:

```bash
cd website
python -m venv .venv
source .venv/bin/activate      # On Fish shell: source .venv/bin/activate.fish
pip install -r requirements.txt
python app.py
```

Open `http://127.0.0.1:5000` in your browser, log in, and navigate to:
- **Lab 5: Subqueries (F2.1 - F2.3)** (`/lab5/books`)
- **Lab 5: Reviews & Sets (F2.4 - F2.6)** (`/lab5/analytics`)
