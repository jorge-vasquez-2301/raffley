defmodule RaffleyWeb.Presence do
  @moduledoc """
  Provides presence tracking to channels and processes.

  See the [`Phoenix.Presence`](https://hexdocs.pm/phoenix/Phoenix.Presence.html)
  docs for more details.
  """
  use Phoenix.Presence,
    otp_app: :raffley,
    pubsub_server: Raffley.PubSub

  defp topic(raffle_id), do: "raffle_watchers:#{raffle_id}"

  def init(_state) do
    {:ok, %{}}
  end

  def handle_metas(topic, %{joins: joins, leaves: leaves}, presences, state) do
    for {username, _presence} <- joins do
      presence = %{id: username, metas: Map.fetch!(presences, username)}
      msg = {:user_joined, presence}
      Phoenix.PubSub.local_broadcast(Raffley.PubSub, "updates:#{topic}", msg)
    end

    for {username, _presence} <- leaves do
      presence = %{id: username, metas: Map.get(presences, username, [])}
      msg = {:user_left, presence}
      Phoenix.PubSub.local_broadcast(Raffley.PubSub, "updates:#{topic}", msg)
    end

    {:ok, state}
  end

  def track_user(raffle_id, current_user) do
    {:ok, _} =
      track(self(), topic(raffle_id), current_user.username, %{
        online_at: System.system_time(:second)
      })
  end

  def subscribe(raffle_id) do
    Phoenix.PubSub.subscribe(Raffley.PubSub, "updates:#{topic(raffle_id)}")
  end

  def list_users(raffle_id) do
    list(topic(raffle_id))
    |> Enum.map(fn {username, %{metas: metas}} -> %{id: username, metas: metas} end)
  end
end
