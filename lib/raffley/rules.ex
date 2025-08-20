defmodule Raffley.Rules do
  def list do
    [
      %{id: 1, text: "Participants must have a high tolerance for puns and dad jokes. 🙃"},
      %{id: 2, text: "Winner must do a victory dance when claiming their price. 💃"},
      %{id: 3, text: "Have fun! 🤪"}
    ]
  end

  def get(id) when is_integer(id) do
    list() |> Enum.find(&(&1.id == id))
  end

  def get(id) when is_binary(id) do
    String.to_integer(id) |> get()
  end
end
