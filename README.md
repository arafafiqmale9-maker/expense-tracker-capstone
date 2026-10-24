# Mobile Money Expense Tracker

Mobile App Development Capstone, 2026

A Flutter mobile app with its own backend and database that helps students track their spending in UGX.

## Team

| Name | Role |
|---|---|
| Male Arafat | Flutter lead |
| Juuko Ryan | Backend lead |
| Sumaya Nabirye | Analyst and integration lead |

## The idea

Mobile Money Expense Tracker lets a student record every expense with an amount, a category, an account (MTN MoMo, Airtel Money or Cash), a date and a short description. The student can set a monthly budget, see how much has been spent and how much remains, and see how spending is shared between categories.

## The problem we solve

Students pay for food, transport, airtime, data and accommodation through many small mobile money payments. A mobile money statement lists the payments but not their purpose, and it gives no budget and no warning. Many students cannot say where their money went and run out of money before the month ends. Our app groups every expense by category and account and shows what is left of the monthly budget.

## Features (seven screens)

1. Login
2. Register
3. Dashboard: total spent, budget remaining and recent expenses
4. Add Expense: amount, category, date, account and description
5. History: search, edit and delete expenses
6. Summary: spending by category
7. Budget: set a monthly budget and see the progress

Each user sees only their own records. Passwords are stored hashed and the app uses a token for every request.

## Screenshots (Figma designs)

<table>
  <tr>
    <td align="center"><img src="app/design/login.png" width="200"><br>Login</td>
    <td align="center"><img src="app/design/register.png" width="200"><br>Register</td>
    <td align="center"><img src="app/design/dashboard.png" width="200"><br>Dashboard</td>
    <td align="center"><img src="app/design/add-expense.png" width="200"><br>Add Expense</td>
  </tr>
  <tr>
    <td align="center"><img src="app/design/history.png" width="200"><br>History</td>
    <td align="center"><img src="app/design/summary.png" width="200"><br>Summary</td>
    <td align="center"><img src="app/design/budget.png" width="200"><br>Budget</td>
    <td></td>
  </tr>
</table>

## Technology

- **Mobile app:** Flutter (Dart)
- **Backend:** REST API that returns JSON over HTTP (FastAPI)
- **Database:** relational database (MySQL) with five tables: users, accounts, categories, expenses and budgets
- **Security:** hashed passwords and token authentication

## Repository structure

| Folder | Contents |
|---|---|
| `app/` | The Flutter project and the Figma screen designs (`app/design/`) |
| `backend/` | The API, with the steps to run it |
| `docs/` | The design document ([Design_Document.pdf](docs/Design_Document.pdf)) and the ERD |

## Project status

- [x] Group formed and repository created
- [x] Design document submitted (24 October)
- [x] Screens designed in Figma
- [ ] Backend running (due 8 November)
- [ ] App connected to the backend (due 15 November)
- [ ] Final code submitted (20 November)
- [ ] Demo (23 November)

## How to run

Run instructions will be added to `backend/README.md` and `app/README.md` as the project is built.
