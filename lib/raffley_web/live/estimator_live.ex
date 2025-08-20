defmodule RaffleyWeb.EstimatorLive do
  use RaffleyWeb, :live_view

  def mount(_params, _session, socket) do
    IO.inspect(self(), label: "MOUNT")

    if connected?(socket) do
      Process.send_after(self(), :tick, 2000)
    end

    # {:ok, socket |> assign(tickets: 0, price: 3), layout: {RaffleyWeb.Layouts, :simple}}
    {:ok, socket |> assign(tickets: 0, price: 3, page_title: "Estimator")}
  end

  def render(assigns) do
    IO.inspect(self(), label: "RENDER")

    ~H"""
    <div class="estimator">
      <h1>Raffle estimator</h1>

      <section>
        <button phx-click="add" phx-value-quantity="5">+</button>
        <div>{@tickets}</div>
        @
        <div>${@price}</div>
        =
        <div>${@tickets * @price}</div>
      </section>

      <form phx-submit="set-price">
        <label>Ticket price: </label>
        <input type="number" name="price" value={@price} />
      </form>
    </div>
    """
  end

  def handle_event("add", %{"quantity" => quantity}, socket) do
    IO.inspect(self(), label: "ADD")
    # {:noreply, socket |> assign(tickets: socket.assigns.tickets + 1)}
    {:noreply, socket |> update(:tickets, &(&1 + String.to_integer(quantity))) |> IO.inspect()}
  end

  def handle_event("set-price", %{"price" => price}, socket) do
    {:noreply, socket |> assign(price: String.to_integer(price))}
  end

  def handle_info(:tick, socket) do
    Process.send_after(self(), :tick, 2000)
    {:noreply, socket |> update(:tickets, &(&1 + 10))}
  end
end
