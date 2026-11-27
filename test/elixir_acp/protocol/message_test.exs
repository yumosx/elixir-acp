defmodule ElixirAcp.Protocol.MessageTest do
  use ExUnit.Case, async: true

  alias ElixirAcp.Protocol.Error
  alias ElixirAcp.Protocol.Message

  test "encodes and decodes a request" do
    assert {:ok, message} = Message.request(1, "initialize", %{"protocolVersion" => 1})
    assert Message.type(message) == :request

    assert {:ok, json} = Message.encode(message)
    assert {:ok, ^message} = Message.decode(json)
  end

  test "builds a notification without an id" do
    assert {:ok, message} = Message.notification("session/update", %{"sessionId" => "session-1"})
    assert Message.type(message) == :notification
    refute Map.has_key?(message, "id")
  end

  test "builds success and error responses" do
    assert {:ok, success} = Message.success("request-1", %{"stopReason" => "end_turn"})
    assert Message.type(success) == :response

    error = Error.invalid_params(%{"field" => "prompt"})
    assert {:ok, response} = Message.error_response(nil, error)

    assert response["error"] == %{
             "code" => -32602,
             "message" => "Invalid params",
             "data" => %{"field" => "prompt"}
           }
  end

  test "omits nil params" do
    assert {:ok, message} = Message.request(1, "initialize")
    refute Map.has_key?(message, "params")
  end

  test "rejects malformed json" do
    assert {:error, %Error{code: -32700}} = Message.decode("{")
  end

  test "rejects invalid JSON-RPC messages" do
    assert {:error, %Error{code: -32600}} =
             Message.decode(~s({"jsonrpc":"1.0","method":"initialize"}))

    assert {:error, %Error{code: -32600}} =
             Message.decode(~s({"jsonrpc":"2.0","id":true,"result":null}))

    assert {:error, %Error{code: -32600}} =
             Message.decode(~s({"jsonrpc":"2.0","id":1,"result":null,"error":{}}))
  end

  test "rejects invalid request ids and methods" do
    assert {:error, %Error{code: -32600}} = Message.request(true, "initialize")
    assert {:error, %Error{code: -32600}} = Message.request(1, "")
    assert {:error, %Error{code: -32600}} = Message.notification(1)
  end
end
