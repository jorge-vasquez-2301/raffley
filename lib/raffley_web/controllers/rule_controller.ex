defmodule RaffleyWeb.RuleController do
  use RaffleyWeb, :controller
  alias Raffley.Rules

  def index(conn, _params) do
    emojis = ~w(😀 😍 😜) |> Enum.random() |> String.duplicate(5)

    rules = Rules.list()

    render(conn, :index, emojis: emojis, rules: rules)
  end

  def show(conn, %{"id" => id}) do
    rule = Rules.get(id)
    render(conn, :show, rule: rule)
  end
end
