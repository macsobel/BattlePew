"""Tests for automatic UbiConnect HID handle recovery in RealHIDTransport."""

from __future__ import annotations

from unittest.mock import MagicMock

from battletag.hardware import RealHIDTransport


def _make_transport() -> RealHIDTransport:
    t = RealHIDTransport(confirm_write=True)
    t.sequences = {"init": {"steps": []}}
    return t


def test_ensure_initialized_reopens_stale_hid_handle_and_recovers() -> None:
    t = _make_transport()
    stale_dev = MagicMock()
    fresh_dev = MagicMock()
    t.dev = stale_dev

    open_calls = 0

    def fake_open() -> None:
        nonlocal open_calls
        open_calls += 1
        t.dev = fresh_dev

    t.open = fake_open  # type: ignore[method-assign]
    t.run_sequence = MagicMock(side_effect=[False, True])  # type: ignore[method-assign]

    assert t.ensure_initialized() is True
    assert stale_dev.close.called
    assert open_calls == 1
    assert t.dev is fresh_dev
    assert t.initialized is True


def test_ensure_initialized_clears_handle_when_unplugged_then_recovers_on_replug() -> None:
    t = _make_transport()
    stale_dev = MagicMock()
    fresh_dev = MagicMock()
    t.dev = stale_dev

    plugged_in = False

    def fake_open() -> None:
        if not plugged_in:
            raise RuntimeError("No device found")
        t.dev = fresh_dev

    t.open = fake_open  # type: ignore[method-assign]
    t.run_sequence = MagicMock(side_effect=[False, True])  # type: ignore[method-assign]

    # First attempt while unplugged: closes stale handle, fails cleanly, leaves dev=None.
    assert t.ensure_initialized() is False
    assert stale_dev.close.called
    assert t.dev is None
    assert t.initialized is False

    # User plugs UbiConnect back in: next ensure_initialized() opens fresh handle and succeeds.
    plugged_in = True
    assert t.ensure_initialized() is True
    assert t.dev is fresh_dev
    assert t.initialized is True


def test_init_captures_any_ubiconnect_serial_dynamically() -> None:
    """Any UbiConnect (not just the original capture's serial) should pass INIT."""
    t = RealHIDTransport(confirm_write=True)
    dev = MagicMock()
    written: list[bytes] = []
    dev.write.side_effect = lambda data: written.append(bytes(data))
    t.dev = dev

    other_serial = "AABBCCDDEEFF0011"
    init_reply = bytes.fromhex(f"0A0001FF00{other_serial}" + "00" * 51)
    rev_reply = bytes.fromhex("04010400010000" + "00" * 57)
    t.read_one = MagicMock(side_effect=[init_reply, rev_reply])  # type: ignore[method-assign]

    assert t.ensure_initialized() is True
    assert t._proxy_ref == other_serial
    # Step 2 (written[1]) must echo the live UbiConnect serial after 00 (report id) + 0A00120101.
    assert written[1][1:14].hex().upper() == f"0A00120101{other_serial}"

