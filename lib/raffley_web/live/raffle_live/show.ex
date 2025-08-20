defmodule RaffleyWeb.RaffleLive.Show do
  alias RaffleyWeb.Presence
  alias Raffley.Tickets
  alias Raffley.Tickets.Ticket
  alias Raffley.Raffles
  use RaffleyWeb, :live_view

  on_mount {RaffleyWeb.UserAuth, :mount_current_user}

  def mount(_params, _session, socket) do
    IO.inspect(self(), label: "MOUNT")
    changeset = Tickets.change_ticket(%Ticket{})
    socket = socket |> assign(form: to_form(changeset))
    {:ok, socket}
  end

  def handle_params(%{"id" => id}, _uri, socket) do
    IO.inspect(self(), label: "HANDLE_PARAMS")
    %{current_user: current_user} = socket.assigns

    if connected?(socket) do
      Raffles.subscribe(id)

      if current_user do
        Presence.track_user(id, current_user)
        Presence.subscribe(id)
      end
    end

    presences = Presence.list_users(id)

    raffle = Raffles.get!(id)

    tickets = Raffles.list_tickets(raffle)

    {:noreply,
     socket
     |> assign(
       raffle: raffle,
       #  featured_raffles: Raffles.featured(raffle),
       page_title: raffle.prize,
       ticket_count: Enum.count(tickets),
       ticket_sum: Enum.sum_by(tickets, & &1.price)
     )
     |> stream(:tickets, tickets)
     |> stream(:presences, presences)
     |> assign_async(:featured_raffles, fn ->
       {:ok, %{featured_raffles: Raffles.featured(raffle)}}
     end)}
  end

  def render(assigns) do
    IO.inspect(self(), label: "RENDER")

    ~H"""
    <div class="raffle-show">
      <.banner :if={@raffle.winning_ticket}>
        <.icon name="hero-sparkles-solid" /> Ticket #{@raffle.winning_ticket_id} Wins!
        <:details>
          {@raffle.winning_ticket.comment}
        </:details>
      </.banner>
      <div class="raffle">
        <img src={@raffle.image_path} />
        <section>
          <.badge status={@raffle.status} />
          <header>
            <div>
              <h2>{@raffle.prize}</h2>
              <h3>{@raffle.charity.name}</h3>
            </div>
            <div class="price">
              ${@raffle.ticket_price} / ticket
            </div>
          </header>
          <div class="totals">
            {@ticket_count} Tickets Sold &bull; ${@ticket_sum} Raised
          </div>
          <div class="description">
            {@raffle.description}
          </div>
        </section>
      </div>
      <div class="activity">
        <div class="left">
          <div :if={@raffle.status == :open}>
            <%= if @current_user do %>
              <.form for={@form} id="ticket-form" phx-change="validate" phx-submit="save">
                <.input field={@form[:comment]} placeholder="Comment..." autofocus />
                <.button>
                  Get A Ticket
                </.button>
              </.form>
            <% else %>
              <.link href={~p"/users/log-in"} class="button">
                Log In To Get A Ticket
              </.link>
            <% end %>
          </div>
          <div id="tickets" phx-update="stream">
            <.ticket :for={{dom_id, ticket} <- @streams.tickets} ticket={ticket} id={dom_id} />
          </div>
        </div>
        <div class="right">
          <.featured_raffles raffles={@featured_raffles} />
          <.raffle_watchers :if={@current_user} presences={@streams.presences} />
        </div>
      </div>
    </div>
    """
  end

  attr :raffles, Phoenix.LiveView.AsyncResult, required: true

  def featured_raffles(assigns) do
    ~H"""
    <section>
      <h4>Featured Raffles</h4>
      <.async_result :let={result} assign={@raffles}>
        <:loading>
          <div class="loading">
            <div class="spinner"></div>
          </div>
        </:loading>
        <:failed :let={{:error, reason}}>
          <div class="failed">
            Yikes: {reason}
          </div>
        </:failed>
        <ul class="raffles">
          <li :for={raffle <- result}>
            <.link navigate={~p"/raffles/#{raffle}"}>
              <img src={raffle.image_path} /> {raffle.prize}
            </.link>
          </li>
        </ul>
      </.async_result>
    </section>
    """
  end

  attr :id, :string, required: true
  attr :ticket, Ticket, required: true

  def ticket(assigns) do
    ~H"""
    <div class="ticket" id={@id}>
      <span class="timeline"></span>
      <section>
        <div class="price-paid">
          ${@ticket.price}
        </div>
        <div>
          <span class="username">
            {@ticket.user.username}
          </span>
          bought a ticket
          <blockquote>
            {@ticket.comment}
          </blockquote>
        </div>
      </section>
    </div>
    """
  end

  def raffle_watchers(assigns) do
    ~H"""
    <section>
      <h4>Who's here?</h4>
      <ul class="presences" id="raffle-watchers" phx-update="stream">
        <li :for={{dom_id, %{id: username, metas: metas}} <- @presences} id={dom_id}>
          <.icon name="hero-user-circle-solid" class="w-5 h-5" />
          {username} ({length(metas)})
        </li>
      </ul>
    </section>
    """
  end

  def handle_event("validate", %{"ticket" => ticket_params}, socket) do
    changeset = Tickets.change_ticket(%Ticket{}, ticket_params)
    socket = socket |> assign(:form, to_form(changeset, action: :validate))
    {:noreply, socket}
  end

  def handle_event("save", %{"ticket" => ticket_params}, socket) do
    %{raffle: raffle, current_user: user} = socket.assigns

    socket =
      case Tickets.create_ticket(raffle, user, ticket_params) do
        {:ok, _ticket} ->
          changeset = Tickets.change_ticket(%Ticket{})

          socket |> assign(form: to_form(changeset))

        {:error, changeset} ->
          socket |> assign(form: to_form(changeset))
      end

    {:noreply, socket}
  end

  def handle_info({:ticket_created, ticket}, socket) do
    socket =
      socket
      |> stream_insert(:tickets, ticket, at: 0)
      |> update(:ticket_count, &(&1 + 1))
      |> update(:ticket_sum, &(&1 + ticket.price))

    {:noreply, socket}
  end

  def handle_info({:raffle_updated, raffle}, socket) do
    {:noreply, socket |> assign(raffle: raffle)}
  end

  def handle_info({:user_joined, presence}, socket) do
    {:noreply, socket |> stream_insert(:presences, presence)}
  end

  def handle_info({:user_left, presence}, socket) do
    if presence.metas == [] do
      {:noreply, socket |> stream_delete(:presences, presence)}
    else
      {:noreply, socket |> stream_insert(:presences, presence)}
    end
  end
end
