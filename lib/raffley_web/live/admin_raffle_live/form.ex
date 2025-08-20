defmodule RaffleyWeb.AdminRaffleLive.Form do
  alias Raffley.Charities
  alias Raffley.Admin
  alias Raffley.Raffles.Raffle
  use RaffleyWeb, :live_view

  def mount(params, _session, socket) do
    socket =
      socket
      |> assign(charity_options: Charities.charity_names_and_ids())
      |> apply_action(socket.assigns.live_action, params)

    {:ok, socket}
  end

  defp apply_action(socket, :new, _params) do
    raffle = %Raffle{}
    changeset = Admin.change_raffle(raffle)
    socket |> assign(page_title: "New Raffle", form: to_form(changeset), raffle: raffle)
  end

  defp apply_action(socket, :edit, %{"id" => id}) do
    raffle = Admin.get_raffle!(id)
    changeset = Admin.change_raffle(raffle)
    socket |> assign(page_title: "New Raffle", form: to_form(changeset), raffle: raffle)
  end

  def render(assigns) do
    ~H"""
    <.header>
      {@page_title}
    </.header>
    <.simple_form for={@form} id="raffle-form" phx-submit="save" phx-change="validate">
      <.input field={@form[:prize]} label="Prize" />
      <.input field={@form[:description]} type="textarea" label="Description" phx-debounce="blur" />
      <.input field={@form[:ticket_price]} type="number" label="Ticket price" />
      <.input
        field={@form[:status]}
        type="select"
        label="Status"
        prompt="Choose a status"
        options={Raffle.status_values()}
      />
      <.input
        field={@form[:charity_id]}
        type="select"
        label="Charity"
        prompt="Choose a charity"
        options={@charity_options}
      />
      <.input field={@form[:image_path]} label="Image Path" />

      <:actions>
        <.button phx-disable-with="Saving...">Save Raffle</.button>
      </:actions>
    </.simple_form>

    <.back navigate={~p"/admin/raffles"}>
      Back
    </.back>
    """
  end

  def handle_event("save", %{"raffle" => raffle_params}, socket) do
    socket = socket |> save_raffle(socket.assigns.live_action, raffle_params)
    {:noreply, socket}
  end

  def handle_event("validate", %{"raffle" => raffle_params}, socket) do
    changeset = Admin.change_raffle(socket.assigns.raffle, raffle_params)
    socket = socket |> assign(form: to_form(changeset, action: :validate))
    {:noreply, socket}
  end

  defp save_raffle(socket, :new, raffle_params) do
    case Admin.create_raffle(raffle_params) do
      {:ok, _raffle} ->
        socket
        |> put_flash(:info, "Raffle created successfully")
        |> push_navigate(to: ~p"/admin/raffles")

      {:error, %Ecto.Changeset{} = changeset} ->
        socket |> assign(form: to_form(changeset))
    end
  end

  defp save_raffle(socket, :edit, raffle_params) do
    case Admin.update_raffle(socket.assigns.raffle, raffle_params) do
      {:ok, _raffle} ->
        socket
        |> put_flash(:info, "Raffle updated successfully")
        |> push_navigate(to: ~p"/admin/raffles")

      {:error, %Ecto.Changeset{} = changeset} ->
        socket |> assign(form: to_form(changeset))
    end
  end
end
