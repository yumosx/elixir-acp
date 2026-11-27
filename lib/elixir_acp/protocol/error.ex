defmodule ElixirAcp.Protocol.Error do
  @moduledoc """
  A JSON-RPC 2.0 error.
  """

  @enforce_keys [:code, :message]
  defexception [:code, :message, :data]

  @type t :: %__MODULE__{
          code: integer(),
          message: String.t(),
          data: term()
        }

  @parse_error -32700
  @invalid_request -32600
  @method_not_found -32601
  @invalid_params -32602
  @internal_error -32603

  @spec parse_error(term()) :: t()
  def parse_error(data \\ nil), do: new(@parse_error, "Parse error", data)

  @spec invalid_request(term()) :: t()
  def invalid_request(data \\ nil), do: new(@invalid_request, "Invalid Request", data)

  @spec method_not_found(term()) :: t()
  def method_not_found(data \\ nil), do: new(@method_not_found, "Method not found", data)

  @spec invalid_params(term()) :: t()
  def invalid_params(data \\ nil), do: new(@invalid_params, "Invalid params", data)

  @spec internal_error(term()) :: t()
  def internal_error(data \\ nil), do: new(@internal_error, "Internal error", data)

  @spec to_map(t()) :: map()
  def to_map(%__MODULE__{code: code, message: message, data: data}) do
    error = %{"code" => code, "message" => message}

    if is_nil(data) do
      error
    else
      Map.put(error, "data", data)
    end
  end

  defp new(code, message, data) do
    %__MODULE__{code: code, message: message, data: data}
  end
end
