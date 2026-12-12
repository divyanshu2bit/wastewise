# How WasteWise suggests dates

WasteWise does not claim to predict the exact moment food becomes unsafe. A suggested date is a planning reminder based on typical storage guidance. Follow the package instructions, your local food-safety guidance, and your own judgment.

## What the app asks for

- The food name and category
- Where it is stored: fridge, freezer, or pantry
- Its state: whole/unopened, opened/cut, raw, or cooked/leftovers
- The purchase or preparation date, which defaults to today

## How the date is chosen

1. **Package date:** when the user chooses this option, WasteWise keeps the date they enter.
2. **Known food guidance:** the local rule list checks the food name, storage location, and state. Examples include refrigerated raw chicken or turkey (1–2 days), refrigerated leftovers (3–4 days), and apples stored in a refrigerator (about 4–6 weeks).
3. **General estimate:** if no specific rule matches, a category-and-storage range is used. Opening or cooking an item shortens this fallback range with a simple 0.65 multiplier. These broad defaults are marked low confidence.
4. **Suggested date:** WasteWise adds the midpoint of the selected range to the purchase/preparation date. The user can edit the result or leave the date blank.

The screen shows the range, confidence, and source next to the editable date. A blank date is stored as null; the item appears as Date unknown and receives no date-based risk score.

The app uses examples from the USDA [FoodKeeper program](https://www.foodsafety.gov/keep-food-safe/foodkeeper-app), the [FDA's food-waste and storage guidance](https://www.fda.gov/food/consumers/how-cut-food-waste-and-maintain-food-safety), and [FoodSafety.gov's cold-storage chart](https://www.foodsafety.gov/food-safety-charts/cold-food-storage-charts). The category fallback ranges and the 0.65 adjustment are WasteWise heuristics, not official recommendations. Product date labels generally describe quality, and no estimate can account for every temperature, handling, or packaging condition.
