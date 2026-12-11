# SESSIONS

## Omar (12/9/2026: ~12AM til commit time.)

- I imported the sunburst template, I retrofitted the files that were already in the environment.

- I also labelled the bits of code that are supposed to be altered in the suburst template.

- I fitted the BFMs into the dut_if.svh template in the sunburst document (needs checking).

- I deleted the sideband_pkg and put everything inside the tb_pkg.sv.

- You can consider the environment at least put in place, there are lots and lots of stuff that are still pending changes.

- The base sunburst document should be adapted into the vseq_base_seq one we got, or the other way around, or it should be gotten rid of altogether.

- I won't consider this a whole lot of things done, but this should get the ball rolling.

# Ziad Mostafa (12/11/2026: 5PM til commit time)

- I deleted the tx agent and rx agent folders and added tx_rx agent folder.
- The new folder has one parametrized tx_rx agent, this agent can be for tx or rx depending on parameters.
- I added a sample() task to both tx and rx bfms to use in tx_rx monitor
