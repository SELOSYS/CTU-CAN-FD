
The point of the refactor:
    - Keep only single counting logic, not per bit-rate
    - Generate only single RX trigger -> Reduce IPT from 2 to 1
    - Achieve simpler design, less logic and better timing!

BTL Inputs:

- Bit time configuration (PROP, PH1, PH2, SJW) - Quasy-static.
- sync_edge - can occur anytime, depends on CAN_RX
- switch to nominal, switch to fd and switch to xl
    - can be active whole bit
- sync_control - type of synchronization
    - changes with PC FSMs RX Trigger
    - registered in PC FSM!
- no_pos_resync - when current CAN_TX is DOMINANT
    - CAN_TX updated at start of bit time
    - positive resynchronization should not take effect then.

BTL Outputs:

- RX Trigger
    - Active at sample point
    - Used to sample the RX Data, change MAC FSM state and provide next TX data.
    - Can occur due to:
        - Regular TSEG1 end
        - Resynchronized TSEG1 end due to TSEG1 lengthened by previous edge.
      All of these conditions are known in advance, thus these can be registered
    - Should be gated by immediate evens that are not plannable ahead, and
      therefore must gate the RX trigger combinatorially:
        - Hard synchronization edge is valid (this can happen in bus idle when
          right in the moment of RX trigger would be just about to occur, dominant
          bit is received), and thus a bit must be restarted with the SYNC right away
        - Positive resynchronization edge that lengthens the TSEG1.

- TX Trigger
    - Active at the end of bit (last cycle of bit)
    - Used to "Stuff" next TX data
    - Can occur due to following plannable events (can be registered):
        - Regular end of TSEG2 - plannable ahead
    - Can occur due to following immediate events (can't be registered)
        - Immediate resynchronization shorter than SJW - edge will cause end
          of TSEG2 immediately, and therefore TX trigger must be set in the
          same cycle -> No time to be registered
        - Hard synchronization - If hard-sync occurs at TSEG2, current bit
          must be immediately ended, and new started. To keep the TX/RX
          triggers alternating, TX Trigger must be generated.

STATE information in BTL:
- Current segment of bit - TSEG1 or TSEG2
    - Held by the FSM.
    - FSM will tick upon the RX / TX trigger!

- Prescaler counter - generates "tq_edge", an enable for the whole machinery
    - Can run all the time when circuit is enabled.
    - Must reset when a segment ends to prevent misalignment between Nominal
      and Data bit rates. This is satisfied always if TX / RX triggers occur
      only with tq_edge!
    - Can be upcounting or downcounting
      - Downcounting needs to know the prescaler at the moment when being
        preloaded (e.g. when RX trigger is active based on bit_rate_d)!
      - Up-counting can compare with bit_rate_q!
      - Lets try to use up-counting!

- Measurements of segments length
  - Two decisions are there:
    1. Single counter for TSEG1 and TSEG2, or separate!
    2. Up-counting or down-counting!

  - In the first version of the refactor, we used single counter there that was down-counting.
  - Now in the second version, lets use two separate up-counting counters!

  - So we will have:
    - segm_cnt_tseg1
    - segm_cnt_tseg2

  - How to check the "regular" end of segment ? The segment counter
    must be compared with "expected segment length":
      - Can the output of such comparison be registered ?
        - IMHO yes because it is plannable (but we must subtract 1 from the segment length)!


- Current bit-rate
    - Now held in PC FSM, but can be moved entirely to BTL and controlled only
      by PC FSM combo outputs active in RX trigger (for switch to DATA).
      For switch to XL bit-rate, the gating by TX trigger can be made inside
      the BTL since BTL has this information!

- Flag holding that "synchronization has already occured"
    - Should be set when synchronization edge occurs
    - Cleared when TSEG1 ends - in sample point!

SYNCHRONIZATION:

Hard synchronization:
- If occurs at TSEG1, then TSEG1 stays, no TX trigger is generated.
- If occurs at TSEG2, TSEG2 ends, TX trigger is generated.

Resynchronization:
- If occurs at TSEG1, it can be:
    - Ignored if SJW = 0
    - Prolong TSEG1 -> No immediate end, no immediate RX trigger, only
      affects "D" of the trigger since it will further shift it!
- If occurs at TSEG2, it can be:
    - immediately end the segment
    - shorten the preloaded segment counter



