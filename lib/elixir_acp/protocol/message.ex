defmodule ElixirAcp.Protocol.Message do
  @moduledoc """
  Constructors and validation for JSON-RPC 2.0 messages used by ACP.
  """

  alias ElixirAcp.Protocol.Error

  @type request_id :: String.t() | integer() | nil
  @type message :: map()

  @spec request(request_id(), String.t(), term()) :: {:ok, message()} | {:error, Error.t()}
  def request(id, method, params \\ nil) do
    with :ok <- validate_request_id(id),
         :ok <- validate_method(method) do
      {:ok, add_params(%{"jsonrpc" => "2.0", "id" => id, "method" => method}, params)}
    end
  end

  @spec notification(String.t(), term()) :: {:ok, message()} | {:error, Error.t()}
  def notification(method, params \\ nil) do
    with :ok <- validate_method(method) do
      {:ok, add_params(%{"jsonrpc" => "2.0", "method" => method}, params)}
    end
  end

  @spec success(request_id(), term()) :: {:ok, message()} | {:error, Error.t()}
  def success(id, result) do
    with :ok <- validate_request_id(id) do
      {:ok, %{"jsonrpc" => "2.0", "id" => id, "result" => result}}
    end
  end

  @spec error_response(request_id(), Error.t()) :: {:ok, message()} | {:error, Error.t()}
  def error_response(id, %Error{} = error) do
    with :ok <- validate_request_id(id) do
      {:ok, %{"jsonrpc" => "2.0", "id" => id, "error" => Error.to_map(error)}}
    end
  end

  @spec encode(message()) :: {:ok, String.t()} | {:error, Error.t()}
  def encode(message) when is_map(message) do
    with {:ok, message} <- validate_message(message),
         {:ok, json} <- Jason.encode(message) do
      {:ok, json}
    else
      {:error, %Error{} = error} -> {:error, error}
      {:error, reason} -> {:error, Error.internal_error(reason)}
    end
  end

  def encode(_message), do: {:error, Error.invalid_request()}

  @spec decode(String.t() | binary()) :: {:ok, message()} | {:error, Error.t()}
  def decode(payload) when is_binary(payload) do
    case Jason.decode(payload) do
      {:ok, message} when is_map(message) -> validate_message(message)
      {:ok, _message} -> {:error, Error.invalid_request()}
      {:error, reason} -> {:error, Error.parse_error(Exception.message(reason))}
    end
  end

  def decode(_payload), do: {:error, Error.parse_error()}

  @spec type(message()) :: :request | :response | :notification | :invalid
  def type(%{"method" => _method} = message) do
    if Map.has_key?(message, "id"), do: :request, else: :notification
  end

  def type(%{"result" => _result}), do: :response
  def type(%{"error" => _error}), do: :response
  def type(_message), do: :invalid

  defp validate_message(%{"jsonrpc" => "2.0", "method" => method} = message) do
    with :ok <- validate_method(method),
         :ok <- validate_request_id_if_present(message) do
      case Map.has_key?(message, "id") do
        true -> {:ok, message}
        false -> {:ok, message}
      end
    end
  end

  defp validate_message(%{"jsonrpc" => "2.0", "id" => id} = message) do
    with :ok <- validate_request_id(id),
         :ok <- validate_response(message) do
      {:ok, message}
    end
  end

  defp validate_message(_message), do: {:error, Error.invalid_request()}

  defp validate_response(%{"result" => _result, "error" => _error}),
    do: {:error, Error.invalid_request()}

  defp validate_response(%{"result" => _result}), do: :ok
  defp validate_response(%{"error" => error}) when is_map(error), do: validate_error(error)
  defp validate_response(_message), do: {:error, Error.invalid_request()}

  defp validate_error(%{"code" => code, "message" => message})
       when is_integer(code) and is_binary(message),
       do: :ok

  defp validate_error(_error), do: {:error, Error.invalid_request()}

  defp validate_request_id_if_present(%{"id" => id}), do: validate_request_id(id)
  defp validate_request_id_if_present(_message), do: :ok

  defp validate_request_id(nil), do: :ok
  defp validate_request_id(id) when is_binary(id), do: :ok
  defp validate_request_id(id) when is_integer(id) and not is_boolean(id), do: :ok
  defp validate_request_id(_id), do: {:error, Error.invalid_request()}

  defp validate_method(method) when is_binary(method) and byte_size(method) > 0, do: :ok
  defp validate_method(_method), do: {:error, Error.invalid_request()}

  defp add_params(message, nil), do: message
  defp add_params(message, params), do: Map.put(message, "params", params)
end
