# Nutripid (Frontend — Mobile App)

A Flutter app that helps students find affordable, nutritious meals. It recommends meals from the user's budget, cooking skill, allergies, disliked ingredients, and pantry. It also plans the week, builds grocery lists, tracks savings, and shows whether each meal is nutritionally adequate for the user.

The backend is a separate FastAPI service (see the backend README). The app only displays what the server computes.

## Tech Stack

- **Flutter** (Dart SDK `^3.12.2`)
- **flutter_riverpod**: state management
- **go_router**: navigation (bottom-nav shell plus standalone routes)
- **dio**: HTTP client with an interceptor that attaches the Supabase token
- **supabase_flutter**: sign-in, sign-up, and password reset
- **flutter_dotenv**: loads configuration from `assets/.env`
- **shared_preferences**: theme choice and grocery checklist
- **image_picker** and **cached_network_image**: photos and image caching
- **Poppins** font and a food-inspired theme (light, dark, system)

## Features

| Feature | What the user can do |
|---|---|
| Authentication | Register with a live password checklist, log in, reset password, sign out |
| Profile | Set budget per meal, cooking skill, activity level, allergies, dislikes, photo |
| Home | See a summary, top recommendations, and quick actions |
| Pantry | Add, edit, and delete ingredients, with unit suggestions from the backend |
| Meals | Browse, search, and open meal details (cost, steps, nutrition) |
| For You | See ranked recommendations; switch between "Best Match" and "Lowest Cost" |
| Nutrition | See a badge on cards and a full section on meal details |
| Meal Planner | Schedule meals by day and slot; past slots are blocked |
| Weekly Plan | Generate a draft week, swap meals, and save it to the planner |
| Savings | See whether the plan keeps the user under budget (week or month) |
| Grocery List | See what to buy, with estimated cost and a saved checklist |
| Favorites | Bookmark meals |
| Recipe Suggestions | Send a recipe (with a photo) to the team and track its review status |
| Settings | Change theme, edit profile, sign out |

## Nutrition on the Meal Screen

The meal detail screen shows the server's result for the signed-in user:

- **Recommended portion:** servings of the dish and cups of rice for that user, for example "1 serving + 2½ cups rice". Tapping the box sets the serving stepper.
- **Verdict:** whether the recommended plate is within, below, or above the calorie target.
- **Add-on hint:** when a dish is unbalanced, the app suggests one optional ingredient, for example "Add 1 egg to balance this meal."
- **Unavailable states:** a missing activity level or a staple meal is shown as "unavailable", never as a failure.

## Architecture

Each feature is split into three layers:

```text
features/<feature>/
├── presentation/   screens, widgets, Riverpod providers
├── domain/         repository contracts (and entities where needed)
└── data/           models, remote datasources, repository implementations
```

Request flow: **Screen → Riverpod controller → Repository → Remote datasource → FastAPI**.

Shared code lives in `lib/core/` (networking, errors, theme service, utilities, common widgets) and `lib/app/` (theme, colors, routes, router, navigation shell).

Design notes:
- Settings has no data layer because it calls no backend endpoint.
- Recommendations are fetched once and re-sorted on the device, so changing the sort is instant.
- Money is always formatted with one shared `formatPeso()` function.

## Navigation

The bottom bar has five tabs: **Home, Meals, Planner, For You, Pantry**. Other screens open on top of these tabs.

| Screen | Route |
|---|---|
| Meal details (outside the tab bar) | `/meal-detail/:id` |
| Weekly Plan | `/meal-planner/weekly-plan` |
| Savings | `/meal-planner/savings` |
| Grocery List | `/grocery-list` |
| Favorites | `/favorites` |
| Suggest a Recipe | `/suggest-recipe` |
| My Suggestions | `/my-suggestions` |
| Profile, Profile Setup, Settings | `/profile`, `/profile-setup`, `/settings` |

All route paths are defined in `lib/app/routes.dart`.

## Setup

Requirements: Flutter SDK, Android Studio or Xcode, a Supabase project, and a running Nutripid backend with all migrations applied (`alembic upgrade head`).

1. Create `assets/.env` with your Supabase project values:

```text
SUPABASE_URL=your-project-url
SUPABASE_PUBLISHABLE_KEY=your-publishable-key
```

2. Set the backend address in `lib/core/networks/api_constants.dart` (`baseUrl`). Use the hosted URL or a local one such as `http://127.0.0.1:8000/api/v1`.
3. Run:

```bash
flutter pub get
flutter run
flutter analyze
flutter test
```

The hosted backend on Render may take a short time to respond after sitting idle.

## Security

- Every backend request carries `Authorization: Bearer <Supabase token>`.
- `assets/.env` is bundled into the app, so put **only** the publishable key in it. The Supabase service-role key belongs only on the backend and must never be placed in this app.
- Keep `assets/.env` out of version control and share a template instead.
- Password rules (8+ characters, upper and lower case, a number, a symbol) are checked in the app and must match the Supabase Auth password policy.

## Known Limitations

- The grocery checklist is stored on the device only and does not sync between devices.
- Staple meals (such as garlic fried rice) show a generic "unavailable" nutrition state.
- Detailed nutrients (protein, carbohydrates, fat) are not shown.
- Automated tests are limited; most checks were done by hand in the app.
- Not yet built: food categories, advanced filters, notifications, and AI-assisted recommendations.

## License

Developed as an undergraduate thesis project.