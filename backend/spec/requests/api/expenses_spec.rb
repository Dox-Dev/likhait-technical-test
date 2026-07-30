require 'rails_helper'

RSpec.describe "Api::Expenses", type: :request do
  let!(:food_category) { Category.create!(name: "Food") }
  let!(:transport_category) { Category.create!(name: "Transport") }

  describe "GET /api/expenses" do
  let!(:expense1) { Expense.create!(description: "Lunch", amount: 100.00, category: food_category, date: Date.yesterday) }
  let!(:expense2) { Expense.create!(description: "Taxi", amount: 50.00, category: transport_category, date: Date.today) }

    it "returns all expenses with category information" do
      get "/api/expenses"

      expect(response).to have_http_status(:success)
      json = JSON.parse(response.body)
      expect(json.length).to eq(2)
    end

    it "returns expenses in descending order by expense date" do
      get "/api/expenses"

      json = JSON.parse(response.body)
      expect(json.first["id"]).to eq(expense2.id)
      expect(json.last["id"]).to eq(expense1.id)
    end

    it "returns a newly created expense at the top of the list even if created before older-dated expenses" do
      older_but_created_last = Expense.create!(description: "Backfilled", amount: 75.00, category: food_category, date: 5.days.ago.to_date)

      get "/api/expenses"

      json = JSON.parse(response.body)
      expect(json.first["id"]).to eq(expense2.id)
      expect(json.last["id"]).to eq(older_but_created_last.id)
    end

    it "breaks ties on the same expense date by putting the most recently created expense on top" do
      new_expense = Expense.create!(description: "Also Today", amount: 20.00, category: food_category, date: Date.today)

      get "/api/expenses"

      json = JSON.parse(response.body)
      expect(json.first["id"]).to eq(new_expense.id)
      expect(json.second["id"]).to eq(expense2.id)
    end
  end

  describe "POST /api/expenses" do
    context "with valid parameters" do
      let(:valid_params) do
        {
          expense: {
            description: "Team Lunch",
            amount: 150.50,
            category_id: food_category.id,
            date: Date.today
          }
        }
      end

      it "creates a new expense" do
        expect {
          post "/api/expenses", params: valid_params, as: :json
        }.to change(Expense, :count).by(1)

        expect(response).to have_http_status(:created)
        json = JSON.parse(response.body)
        expect(json["description"]).to eq("Team Lunch")
        expect(json["amount"]).to eq(150.5)
      end
    end

    context "with invalid parameters" do
      it "with negative amounts" do
        invalid_params = {
          expense: {
            description: "Invalid expense",
            amount: -100.00,
            category_id: food_category.id,
            date: Date.today
          }
        }

        expect {
          post "/api/expenses", params: invalid_params, as: :json
        }.to change(Expense, :count).by(1)

        expect(response).to have_http_status(:created)
      end

      it "with empty descriptions" do
        invalid_params = {
          expense: {
            description: "",
            amount: 100.00,
            category_id: food_category.id,
            date: Date.today
          }
        }

        expect {
          post "/api/expenses", params: invalid_params, as: :json
        }.to change(Expense, :count).by(1)

        expect(response).to have_http_status(:created)
      end

      it "with a date more than a day in the future" do
        invalid_params = {
          expense: {
            description: "Time travel",
            amount: 100.00,
            category_id: food_category.id,
            date: 2.days.from_now.to_date
          }
        }

        expect {
          post "/api/expenses", params: invalid_params, as: :json
        }.not_to change(Expense, :count)

        expect(response).to have_http_status(:unprocessable_entity)
        json = JSON.parse(response.body)
        expect(json["errors"]).to include("Date can't be in the future")
      end
    end
  end

  describe "PATCH /api/expenses/:id" do
    let!(:expense) { Expense.create!(description: "Lunch", amount: 100.00, category: food_category, date: Date.today) }

    it "rejects updating an expense to a date more than a day in the future" do
      patch "/api/expenses/#{expense.id}", params: { expense: { date: 2.days.from_now.to_date } }, as: :json

      expect(response).to have_http_status(:unprocessable_entity)
      json = JSON.parse(response.body)
      expect(json["errors"]).to include("Date can't be in the future")
      expect(expense.reload.date).to eq(Date.today)
    end
  end
end
