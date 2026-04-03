# ERD to SQL Generator

A lightweight Python tool that transforms database blueprints into professional SQL `CREATE TABLE` and `FOREIGN KEY` statements.

## 🚀 Overview

This tool allows you to design your database in a clean, human-readable format (like the ones from **dbdiagram.io**) and instantly convert it into deployment-ready MySQL code.

## 📁 Key Files

- **`erd_to_sql_generator.py`**: The main transformation logic.
- **`blueprint.dbml`**: A sample database blueprint representing the system layout.
- **`final_schema.sql`**: The generated SQL output.

---

## 🛠️ How it Works

The generator follows a systematic approach:

1.  **Parsing**: It reads the blueprint and identifies `Table` definitions, column constraints (PK, UNIQUE, INCREMENT), and standalone `Ref` relationships.
2.  **Type Mapping**: It maps generic types (like `boolean` or `int`) to the appropriate MySQL-supported types (`TINYINT(1)` or `INT`).
3.  **Relational Logic**: It groups all `Ref` declarations and converts them into `ALTER TABLE` statements at the end of the file.
4.  **Enum Handling**: It supports custom `Enum` types and translates them into MySQL `ENUM(...)` column definitions.

---

## 📦 Usage

To generate your SQL schema, run the following command in your terminal:

```bash
python3 erd_to_sql_generator.py blueprint.dbml final_schema.sql
```

---

## ✨ Features

- **Primary Key Detection**: Automatically identifies and sets `PRIMARY KEY`.
- **Foreign Key Integration**: Handles relationships with `ON DELETE CASCADE` or `SET NULL` options.
- **Default Constraints**: Supports simple defaults and complex functions like `now()`.
- **Blueprint Visualization**: The `.dbml` blueprints can be visualized directly in tools like [dbdiagram.io](https://dbdiagram.io).

---

> [!TIP]
> Always review the final SQL for any project-specific constraints or indexing requirements before deploying to a production database.
