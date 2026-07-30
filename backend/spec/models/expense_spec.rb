require 'rails_helper'

RSpec.describe Expense, type: :model do
  let(:category) { Category.create!(name: "Food") }

  describe "date validation" do
    it "is valid with today's date" do
      expense = Expense.new(description: "Lunch", amount: 10.0, category: category, date: Date.current)

      expect(expense).to be_valid
    end

    it "is valid with a past date" do
      expense = Expense.new(description: "Lunch", amount: 10.0, category: category, date: Date.yesterday)

      expect(expense).to be_valid
    end

    it "is valid with tomorrow's date to allow for clients in UTC+ timezones" do
      expense = Expense.new(description: "Lunch", amount: 10.0, category: category, date: Date.tomorrow)

      expect(expense).to be_valid
    end

    it "is invalid with a date more than a day in the future" do
      expense = Expense.new(description: "Lunch", amount: 10.0, category: category, date: 2.days.from_now.to_date)

      expect(expense).not_to be_valid
      expect(expense.errors[:date]).to include("can't be in the future")
    end
  end
end
