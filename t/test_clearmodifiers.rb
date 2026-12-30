#!/usr/bin/env ruby

require "minitest"
require "fiddle/import"
require "shellwords"
require "./xdo_test_helper"

module X
  extend Fiddle::Importer
  dlload "libX11.so.6", "libXi.so.6", "libXtst.so.6"
  extern "void *XOpenDisplay(char *)"
  extern "int XSync(void *, int)"
  extern "int XQueryKeymap(void *, char *)"
  extern "void *XOpenDevice(void *, unsigned long)"
  extern "int XTestFakeDeviceKeyEvent(void *, void *, int, int, void *, int, unsigned long)"
end

class XdotoolClearModifiersTests < Minitest::Test
  include XdoTestHelper
  CONTROL_L = 37

  # Play the user's hand on the X server's own keyboard, not the XTEST one.
  def user_key(is_press)
    @display ||= X.XOpenDisplay(nil)
    id = `xinput list`.b[/^(?!.*XTEST).*id=(\d+).*slave +keyboard/, 1].to_i
    X.XTestFakeDeviceKeyEvent(@display, X.XOpenDevice(@display, id), CONTROL_L, is_press, nil, 0, 0)
    X.XSync(@display, 0)
  end

  def control_down?
    keymap = "\0" * 32
    X.XQueryKeymap(@display, keymap)
    keymap.unpack1("b*")[CONTROL_L] == "1"
  end

  def test_restores_only_keys_the_user_still_holds
    user_key(1)
    xdotool_ok "type --clearmodifiers hello"
    assert control_down?, "still held, should be restored"

    typing = Thread.new { xdotool_ok "type --clearmodifiers --delay 100 hello" }
    sleep 0.25
    user_key(0)
    typing.join
    refute control_down?, "released while typing, should stay up"
  end
end # class XdotoolClearModifiersTests
