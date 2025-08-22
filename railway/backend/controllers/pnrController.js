const axios = require('axios');

exports.getPNRStatus = async (req, res) => {
  try {
    const { pnrNumber } = req.params;

    const options = {
      method: 'GET',
      url: `https://irctc-indian-railway-pnr-status.p.rapidapi.com/getPNRStatus/${pnrNumber}`,
      headers: {
        'x-rapidapi-key': 'd4822c456bmshb683d14fbf89b72p1e2b4ejsn6fbfa97f81dc',
        'x-rapidapi-host': 'irctc-indian-railway-pnr-status.p.rapidapi.com'
      }
    };

    const response = await axios.request(options);
    
    // Transform the response to match our frontend expectations
    const transformedData = {
      trainName: response.data.data.trainName,
      pnrNumber: response.data.data.pnrNumber,
      status: response.data.data.chartStatus,
      date: response.data.data.dateOfJourney,
      passengerDetails: [{
        name: `Passenger 1`,
        status: response.data.data.chartStatus
      }]
    };

    res.json(transformedData);
  } catch (error) {
    console.error('PNR Status Error:', error.response?.data || error.message);
    res.status(500).json({
      message: 'Error fetching PNR status',
      error: error.response?.data || error.message
    });
  }
}; 