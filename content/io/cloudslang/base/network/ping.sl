#   Copyright 2024 Open Text
#   This program and the accompanying materials
#   are made available under the terms of the Apache License v2.0 which accompany this distribution.
#
#   The Apache License is available at
#   http://www.apache.org/licenses/LICENSE-2.0
#
#   Unless required by applicable law or agreed to in writing, software
#   distributed under the License is distributed on an "AS IS" BASIS,
#   WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
#   See the License for the specific language governing permissions and
#   limitations under the License.
#
########################################################################################################################
#!!
#! @description: Pings an address.
#!
#! @input address: Address to ping.
#! @input ttl: Time to live ping parameter.
#! @input size: Ping buffer size.
#! @input timeout: Timeout in milliseconds to wait for reply.
#!
#! @output message: Error message if error occurred.
#! @output is_up: Whether pinged address is up or not.
#!
#! @result UP: Address is up.
#! @result DOWN: Address is down.
#! @result FAILURE: Ping cannot be performed due to an error.
#!!#
########################################################################################################################

namespace: io.cloudslang.base.network

operation:
  name: ping

  inputs:
    - address
    - ttl:
        default: "64"
        required: false
    - size:
        default: "32"
        required: false
    - timeout:
        default: "1000"
        required: false

  python_action:
    script: |
        try:
          import os, re, socket, subprocess
          is_up = False
          is_error = False
          address = str(address)
          hostname_pattern = r'^(?:[A-Za-z0-9](?:[A-Za-z0-9-]{0,61}[A-Za-z0-9])?)(?:\.(?:[A-Za-z0-9](?:[A-Za-z0-9-]{0,61}[A-Za-z0-9])?))*\.?$'
          numeric_pattern = r'^-?[0-9]+$'
          valid_address = len(address) <= 253 and re.match(hostname_pattern, address)
          if not valid_address and ':' in address:
            try:
              socket.inet_pton(socket.AF_INET6, address)
              valid_address = True
            except (AttributeError, socket.error):
              # Older Python runtimes may not expose inet_pton; only allow
              # IPv6 characters in that case, while argv execution remains shell-free.
              valid_address = re.match(r'^[0-9A-Fa-f:.]+$', address)
          if not valid_address:
            raise ValueError("Address must be a hostname or IP address.")
          ttl = str(ttl)
          size = str(size)
          timeout = str(timeout)
          if not re.match(numeric_pattern, ttl) or not re.match(numeric_pattern, size) or not re.match(numeric_pattern, timeout):
            raise ValueError("TTL, size, and timeout must be numeric.")
          if os.path.isdir('/usr'):
            response = subprocess.call(["ping", "-c", "1", "-t", ttl, "-s", size, "-W", timeout, address], shell=False)
          else:
            response = subprocess.call(["ping", "-n", "1", "-i", ttl, "-l", size, "-w", timeout, address], shell=False)
          if response == 0:
            message = (address + " is up! \n")
            is_up = True
          else:
            message = (address + " is down! \n")
        except Exception as e:
          message = e
          is_error = True

  outputs:
     - message
     - is_up: ${ str(is_up) }

  results:
    - FAILURE: ${ is_error }
    - UP: ${ is_up }
    - DOWN
