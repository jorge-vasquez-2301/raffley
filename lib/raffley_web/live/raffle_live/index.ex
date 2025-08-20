defmodule RaffleyWeb.RaffleLive.Index do
  alias Raffley.Charities
  alias Raffley.Raffles.Raffle
  use RaffleyWeb, :live_view

  alias Raffley.Raffles

  def mount(_params, _session, socket) do
    socket = socket |> assign(charity_options: Charities.charity_names_and_slugs())
    {:ok, socket}
  end

  def handle_params(params, _uri, socket) do
    # form = to_form(%{"q" => "", "status" => "", "sort_by" => ""})
    socket =
      socket
      |> stream(:raffles, Raffles.filter(params), reset: true)
      |> assign(form: to_form(params))

    # IO.inspect(socket.assigns.streams.raffles, label: "MOUNT")

    # socket =
    #   socket
    #   |> attach_hook(:log_stream, :after_render, fn socket ->
    #     IO.inspect(socket.assigns.streams.raffles, label: "AFTER RENDER")
    #     socket
    #   end)

    {:noreply, socket}
  end

  def render(assigns) do
    ~H"""
    <div class="raffle-index">
      <.banner :if={false}>
        <.icon name="hero-sparkles-solid" /> Mystery Raffle Coming Soon!
        <:details :let={vibe}>
          To Be Revealed Tomorrow {vibe}
        </:details>
        <:details>
          Any guesses?
        </:details>
      </.banner>

      <.filter_form form={@form} charity_options={@charity_options} />

      <div class="raffles" id="raffles" phx-update="stream">
        <div id="empty" class="no-results only:block hidden">
          No raffles found. Try changing your filters.
        </div>
        <.raffle_card :for={{dom_id, raffle} <- @streams.raffles} raffle={raffle} id={dom_id} />
      </div>
    </div>
    """
  end

  attr :raffle, Raffley.Raffles.Raffle, required: true
  attr :id, :string, required: true

  def raffle_card(assigns) do
    ~H"""
    <.link navigate={~p"/raffles/#{@raffle}"} id={@id}>
      <div class="card">
        <div class="charity">
          {@raffle.charity.name}
        </div>
        <img src={@raffle.image_path} alt="" />
        <h2>{@raffle.prize}</h2>
        <div class="details">
          <div class="price">${@raffle.ticket_price} / ticket</div>
          <.badge status={@raffle.status} />
        </div>
      </div>
    </.link>
    """
  end

  attr :form, Phoenix.HTML.Form, required: true
  attr :charity_options, :list, required: true

  def filter_form(assigns) do
    ~H"""
    <.form for={@form} id="filter-form" phx-change="filter" phx-submit="filter">
      <.input field={@form[:q]} placeholder="Search..." autocomplete="off" phx-debounce="500" />

      <.input type="select" field={@form[:status]} prompt="Status" options={Raffle.status_values()} />

      <.input type="select" field={@form[:charity]} prompt="Charity" options={@charity_options} />

      <.input
        type="select"
        field={@form[:sort_by]}
        prompt="Sort By"
        options={[
          Prize: "price",
          "Price: High to Low": "ticket_price_desc",
          "Price: Low to High": "ticket_price_asc",
          Charity: "charity"
        ]}
      />

      <.link patch={~p"/raffles"}>
        Reset
      </.link>
    </.form>
    """
  end

  def handle_event("filter", params, socket) do
    params =
      params |> Map.take(~w(q status sort_by charity)) |> Map.reject(fn {_, v} -> v == "" end)

    socket = socket |> push_patch(to: ~p"/raffles?#{params}")

    {:noreply, socket}
  end
end
