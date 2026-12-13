# Voice Lift by Zone

![Version 1.2.1](docs/badges/version.svg) ![Q-SYS Designer 10.5.1 F6](docs/badges/designer.svg) [![License GPLv3](docs/badges/license.svg)](LICENSE)

Plan voice reinforcement for 1–16 microphone inputs and 2–8 speaker zones. Map boundary microphones and Shure MXA925 coverage to a mix-minus matrix that excludes each pickup zone.

[![Download Q-SYS ZIP](docs/badges/download.svg)](https://github.com/aronscolaro/qsys-voice-lift/raw/refs/heads/main/downloads/qsys-voice-lift.zip)　[SHA-256](downloads/SHA256SUMS.txt)　·　**Developed by Aron Scolaro**　·　[aronscolaro.com](https://aronscolaro.com)

![Room planner with table, four zones and room preset controls](docs/images/voice-lift-01-planner.png)

The room planner shows four speaker zones and eight preset slots. Recalling a room leaves voice lift muted for review.

Check the **Sources** and **Sends** tabs before enabling voice lift. In this example Mic 1 covers Z3, so only Z1, Z2 and Z4 have available sends. Verify coverage and gain with the actual microphones and speakers.

Extract the ZIP and install **Plugins/Voice Lift by Zone.qplug**. Keep one installed copy per plugin ID.

## Panels and properties

Captured in Q-SYS Designer 10.5.1 on Windows in local emulation (F6).

<details>
<summary>Input and zone counts</summary>

![Voice Lift properties with eight inputs and four zones](docs/images/voice-lift-properties.png)

</details>

<details>
<summary>Send matrix and pickup exclusion</summary>

![Mic 1 has three sends at −24 dB and a blocked path to pickup zone Z3](docs/images/voice-lift-03-sends.png)

</details>

## Offline planner and source

- [View the editable plugin source (.qplug)](Voice%20Lift%20by%20Zone.qplug)
- [Download the offline room planner (.html)](docs/room-planner.html)

Open the offline room planner in a browser to try it with simulated data. Drag the table or switch between **Boardroom** and **Presentation** to see which speakers receive each microphone.

![Simulated floor plan with a table, microphones, speakers, and the send matrix](docs/room-planner.png)

## Plan the room and save table presets

1. In **Room planner**, click **Start room editor**. Copy the full address shown next to the button and open it on a computer connected to the control network. The plugin serves the editor. The initial port is 54825. Use a different port for each instance running on the same Core. **Stop room editor** ends the session. [Q-SYS TCP server](https://help.qsys.com/Content/Control_Scripting/Using_Lua_in_Q-Sys/TcpSocketServer.htm)
2. Set the width and depth in meters under **Room dimensions**. Drag the table, microphones, and speakers into position. Use the **Inspector** to enter coordinates, resize the table, or rotate it in 90° increments. The arrow keys move the selected object by 10 cm. Hold **Shift** to move it by 50 cm.
3. Click **+ Microphone** and assign an available input. For a table boundary microphone, enable **Attach to table** to move and rotate it with the table. Place a direct lobe input at the center of that lobe’s pickup area. For **MXA925 / Automix**, place the array on the ceiling plan and enter the physical MXA’s **Control IP**. Click **+ Speaker** and use **Output zone** to assign the speaker to its output. Multiple speakers can share an output.
4. The **Routing preview** updates as you drag. The plugin blocks the speaker zones closest to each pickup point, including ties, and any speakers within the **Exclusion radius**. Use **Additional pickup zones** to block more zones. A zone without speakers on the plan receives no send. Automix feeds outputs with **Receive Automix** enabled. **Apply layout** writes the map to the matrix and mutes voice lift. Existing gain settings are retained.
5. To save a table position, click **Save preset**, choose one of the eight slots, enter a name, and click **Save and apply**. Save another slot after changing the position. **Recall** restores the room dimensions, table, microphones and their attachments, and speaker positions and zones. The plugin recalculates the sends using the current device assignments. IP addresses and gains are shared across presets. In the native panel, **Recall preset** does the same thing and **Save applied layout** saves the last layout you applied. You can expose **RoomSlot** and **RoomRecall** in a UCI. The offline planner stores presets in the browser.
6. To link an MXA automatic coverage area to the table, enable **Use table footprint** and set the area number and array rotation relative to the floor plan axes. Use **Additional pickup zones** to record other active areas in that Automix. After applying or recalling the layout, select the same MXA and dynamic coverage area on the **MXA925** tab. Click **Read microphone**, then **Use table bounds** and **Apply rectangle**. The input can feed voice lift once the microphone confirms the expected area and its inclusion in Automix. Use **Include in Automix** to include a muted area.

## Install and connect audio

If you are upgrading from version 1.0, replace `Voice Lift por Zonas.qplug` in your Plugins folder so there is one installed edition of Voice Lift by Zone.

1. On the Windows computer running Designer, copy `Voice Lift by Zone.qplug` to `Documents\QSC\Q-Sys Designer\Plugins` and reopen Designer. Under **Schematic Elements → Plugins → Audio**, drag **Voice Lift by Zone** into the schematic. [Install Q-SYS plugins](https://support.qsys.com/en_US/application-notes/how-to-%7C-installing-custom-plugins-to-q-sys-designer)
2. Set **Inputs** and **Zones** in the block properties. Connect each microphone signal to a **Mic** pin. Connect each **Zone** pin to its speaker zone output chain. The plugin contains the audio matrix. [Q-SYS native mixer](https://help.qsys.com/Content/Schematic_Library/mixer.htm)
3. Open the panel in emulation (**F6**) or on the Core. Name the outputs in **Zones**, for example *Front*, *Back*, and *Foyer*. In **Sources**, choose each input’s profile and select the zones where it picks up speech. An input without a pickup map is muted.

| Sources profile | Signal at the Mic pin | Configuration |
| --- | --- | --- |
| Boundary | Individual boundary microphone channel, after the preamp or interface | Mark the pickup position. Set gain and phantom power for the microphone model. If you use an external automixer, keep the individual outputs in the voice lift path. |
| MXA925 / L1 through L8 | Direct Dante output of the selected lobe | Assign the physical MXA and mark the **lobe’s** pickup zone. Lobe mode uses **Automatic Coverage Off**. |
| MXA925 / Automix | One Dante Automix output from the microphone | Assign the physical MXA and mark **all** zones covered by its active areas. Enable **Receive Automix** in **Zones** for the outputs that should receive this signal. Pickup zones stay blocked. |

The MXA925 provides up to eight direct outputs in lobe mode. Shure specifies this mode for multizone voice lift that routes speech from each zone independently. With automatic coverage enabled, up to eight areas can contribute to one Automix output. Set up Dante subscriptions in the audio design. The IP address in the plugin is used to control the microphone. [MXA925 coverage and outputs](https://pubs.shure.com/view/guide/MXA925/en-US.pdf#page=15)

## Assign MXA925 control addresses

Selecting an MXA925 profile in **Sources** displays the device selector and a **Control IP for MXA** field for that device. Use one entry per physical microphone. Three lobes from one array can all use **MXA 1** and share its address. Assign inputs from a second array to **MXA 2** and enter its address there. The IP fields are hidden in a design that uses boundary microphones only.

On the **MXA925** tab, select a device and click **Read microphone**. The plugin queries the model and mode at the configured address over TCP port 2202. If the mode differs from the selected profile, the panel offers **Enable automatic coverage** or **Enable lobe mode**. That changes the mode for the whole microphone and can affect the Dante outputs used for conferencing. Use the selector to read and configure each MXA. [MXA925 control protocol](https://www.shure.com/en-US/docs/commandstrings/MXA925)

## Set automatic coverage bounds

1. Select **MXA925 / Automix** for the input and open the **MXA925** tab. Click **Read microphone**. Enable automatic coverage if the panel shows lobe mode.
2. Select an index in **Area 1–8**. The device ships with one dynamic area. Choose an existing dynamic area to resize it. Create additional areas in Shure Designer under **Coverage → Add coverage**. You can read, include, or mute a dedicated area from the plugin. [MXA925 coverage areas](https://pubs.shure.com/view/guide/MXA925/en-US.pdf#page=17)
3. Enter **X minimum**, **Y maximum**, **X maximum**, and **Y minimum** in meters relative to the center and axes of the installed microphone. For example, X from −2 to +2 m and Y from −1 to +2 m describes a 4 × 3 m area. The yellow outline shows the draft. The green outline shows the last device reading. Click **Apply rectangle**. The panel confirms the change after reading all four bounds back from the MXA. Width and depth may range from 1.83 to 15.24 m, the area’s center can be up to 7.62 m from the microphone, and areas must follow the manufacturer’s overlap rules. Check the array orientation before transferring measurements from a plan. [Shure command coordinates and limits](https://www.shure.com/en-US/docs/commandstrings/MXA925)
4. To use that rectangle exclusively, select each other existing area and click **Mute area**. Check **included in Automix** for the desired area. This affects any call that receives Automix.
5. To attenuate sounds from outside the areas, set **Virtual Acoustic Boundary** from **0** (off) to **20** and click **Apply strength**. The setting applies to the whole microphone. Test with one person speaking inside the area and another outside it. The rejection you get depends on the room acoustics and array placement. [MXA925 Virtual Acoustic Boundary](https://pubs.shure.com/view/guide/MXA925/en-US.pdf#page=42)

## Adjust voice lift

In **Sends**, each row is an input and each column is an output. **Pickup zone** identifies a blocked return. **Send** allows routing at the indicated gain. **Muted** interrupts the route. Use **Output zone** to listen to one zone at a time during setup. Eligible sends start at **−24 dB digital** and voice lift starts muted. The operating gain depends on the microphones, speakers, and room.

For example, with a boundary microphone at each end of a room, mark **Z1** for the front input and **Z2** for the rear input. A front participant can be heard through the rear speakers and vice versa. For a table covered by an MXA in automatic coverage mode, mark all zones that intersect the table. To feed the foyer with that Automix, enable **Receive Automix** for the foyer output. [Shure zoned voice lift application](https://help.shure.com/en-US/insights/voice-lift-takes-communication-to-a-new-level)

Check the pins with the amplifiers at a low level. Select one output and click **Enable voice lift**. Speak from each position and check gain and feedback margin. Adjust only the sends you need. Select **All zones** when you finish. The master enable and status can be exposed as control pins.

The plugin returns to master mute on startup, when you change the pickup map, profile, or IP assignment, and when it sends a change to an MXA. After editing an area, review the zones it covers before enabling voice lift again. The installer assigns speakers to zones. The panel queries one MXA at a time. Click **Read microphone** on the corresponding device to check changes made by another system.

## Validation

Run `lua tests/simulate.lua` from the repository with Lua 5.3 and `dkjson` or `rapidjson`. The simulation covers pins, pages, mix-minus, IP assignments, MXA transactions, fragmented HTTP requests, the room planner matrix, preset changes and recall, restoration with a different input count, and table area confirmation. Room preset recall and the send matrix were checked in F6. Live audio and microphone coverage require on-site validation. [Q-SYS emulation mode](https://help.qsys.com/Content/Q-Sys_Designer/003_Emulate_Mode.htm)

## License

Copyright © 2026 Aron Scolaro. This project is licensed under the [GNU General Public License v3.0](LICENSE). Personal and commercial use are permitted under the license. Preserve copyright and license notices and provide the corresponding source as required when redistributing.
