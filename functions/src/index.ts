import {setGlobalOptions} from "firebase-functions";

setGlobalOptions({
  region: "asia-southeast1",
  maxInstances: 10,
});

export {
  suggestExpenseCategory,
} from "./category/suggest_expense_category";
