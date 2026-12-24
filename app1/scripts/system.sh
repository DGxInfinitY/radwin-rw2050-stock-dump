#!/bin/sh

uci set system.@system[0].log_file='/common/oduLinux.log'
uci set system.@system[0].log_type='file'
uci set system.@system[0].log_size='100'
uci set system.@system[0].log_buffer_size='2048'
uci set system.@system[0].log_remote='0'

uci commit system
